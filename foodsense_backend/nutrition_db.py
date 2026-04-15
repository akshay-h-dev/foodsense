from __future__ import annotations

import os
import re
from dataclasses import dataclass
from typing import Any, Dict, Optional, Tuple
from dotenv import load_dotenv
import pandas as pd
import requests

try:
    from rapidfuzz import fuzz, process  # type: ignore

    _HAS_RAPIDFUZZ = True
except Exception:
    import difflib

    _HAS_RAPIDFUZZ = False


NUTRITION_KEYS = ("calories", "protein", "carbs", "fat", "fibre")


def _norm(s: str) -> str:
    return re.sub(r"[^a-z0-9]+", " ", str(s).strip().lower()).strip()


def _normalize_food_label(s: str) -> str:
    """Convert Food101-style labels to human-readable names before any lookup.

    Examples:
        'french_fries' -> 'french fries'
        'ice_cream'    -> 'ice cream'
        'hot_dog'      -> 'hot dog'
    """
    return re.sub(r"[_\-]+", " ", str(s).strip()).strip()


def _norm_col(s: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", str(s).strip().lower()).strip("_")


def _to_float(v: Any) -> Optional[float]:
    try:
        if v is None:
            return None
        if isinstance(v, str) and not v.strip():
            return None
        x = float(v)
        if x != x:  # NaN
            return None
        return x
    except Exception:
        return None


def _pick_col(columns_norm: Dict[str, str], candidates: Tuple[str, ...]) -> Optional[str]:
    """
    columns_norm: mapping {original_col: normalized_col}
    candidates: normalized keywords to match
    """
    for orig, c in columns_norm.items():
        for kw in candidates:
            if kw in c:
                return orig
    return None


@dataclass(frozen=True)
class NutritionResult:
    source: str
    calories: Optional[float]
    protein: Optional[float]
    carbs: Optional[float]
    fat: Optional[float]
    fibre: Optional[float]

    def to_public_json(self) -> Dict[str, Any]:
        return {
            "source": self.source,
            "calories": self.calories,
            "protein": self.protein,
            "carbs": self.carbs,
            "fat": self.fat,
            "fibre": self.fibre,
            "per": "100g",
        }


class NutritionDB:
    """
    Loads the Anuvaad Indian Nutrition database (Excel) once at startup and provides:
    - fuzzy search over food names (Indian DB first)
    - USDA FoodData Central fallback
    """

    def __init__(
        self,
        indian_xlsx_path: str = os.path.join("data", "Anuvaad_INDB_2024.11.xlsx"),
        usda_url: str = "https://api.nal.usda.gov/fdc/v1/foods/search",
        indian_min_score: int = 85,
        timeout_s: int = 15,
    ) -> None:
        self.indian_xlsx_path = indian_xlsx_path
        self.usda_url = usda_url
        self.indian_min_score = indian_min_score
        self.timeout_s = timeout_s

        self._df: Optional[pd.DataFrame] = None
        self._name_col: Optional[str] = None
        self._cols: Dict[str, Optional[str]] = {k: None for k in NUTRITION_KEYS}
        self._names_norm: Optional[list[str]] = None
        self._names_raw: Optional[list[str]] = None

        self._load_indian_db()

    def _load_indian_db(self) -> None:
        if not os.path.exists(self.indian_xlsx_path):
            print(f"[nutrition_db] Indian DB not found at {self.indian_xlsx_path}")
            self._df = None
            return

        try:
            df = pd.read_excel(self.indian_xlsx_path)  # requires openpyxl in env
        except Exception as e:
            print(f"[nutrition_db] Failed to load Indian DB: {e}")
            self._df = None
            return

        # Normalize column names to make matching resilient.
        columns_norm = {c: _norm_col(c) for c in df.columns}

        name_col = _pick_col(columns_norm, ("food_name", "foodname", "name", "food"))
        if name_col is None:
            # Fallback: first non-numeric / object-like column.
            for c in df.columns:
                if df[c].dtype == object:
                    name_col = c
                    break

        # Nutrient columns (heuristics across naming conventions).
        calories_col = _pick_col(columns_norm, ("energy_kcal", "energy", "kcal", "calorie"))
        protein_col = _pick_col(columns_norm, ("protein",))
        carbs_col = _pick_col(columns_norm, ("carbohydrate", "carb", "cho", "carbs"))
        fat_col = _pick_col(columns_norm, ("fat", "total_fat", "lipid"))
        fibre_col = _pick_col(columns_norm, ("fibre", "fiber", "dietary_fiber"))

        self._df = df
        self._name_col = name_col
        self._cols = {
            "calories": calories_col,
            "protein": protein_col,
            "carbs": carbs_col,
            "fat": fat_col,
            "fibre": fibre_col,
        }

        if self._name_col is not None:
            names_raw = df[self._name_col].astype(str).fillna("").tolist()
            names_norm = [_norm(x) for x in names_raw]
            self._names_raw = names_raw
            self._names_norm = names_norm

        print(
            f"[nutrition_db] Indian DB loaded: rows={len(df)} "
            f"name_col={self._name_col!r} cols={self._cols}"
        )

    def search_indian_db(self, food_name: str) -> Optional[NutritionResult]:
        """
        Fuzzy match food_name in Indian DB and return per-100g macros.
        Returns None if no sufficiently close match.
        """
        if self._df is None or self._name_col is None or not self._names_norm or not self._names_raw:
            return None

        query = _norm(food_name)
        if not query:
            return None

        best_idx: Optional[int] = None
        best_score: float = 0.0

        if _HAS_RAPIDFUZZ:
            # process.extractOne returns (match, score, index)
            match = process.extractOne(query, self._names_norm, scorer=fuzz.WRatio)
            if match:
                _, score, idx = match
                best_idx = int(idx)
                best_score = float(score)
        else:
            # difflib gives match strings; convert back to index via first occurrence.
            matches = difflib.get_close_matches(query, self._names_norm, n=1, cutoff=0.0)
            if matches:
                m = matches[0]
                best_idx = self._names_norm.index(m)
                # Rough, comparable scoring (0..100)
                best_score = difflib.SequenceMatcher(None, query, m).ratio() * 100

        if best_idx is None or best_score < self.indian_min_score:
            return None

        row = self._df.iloc[best_idx]

        def get(col: Optional[str]) -> Optional[float]:
            if not col or col not in row.index:
                return None
            return _to_float(row[col])

        return NutritionResult(
            source="indian_db",
            calories=get(self._cols["calories"]),
            protein=get(self._cols["protein"]),
            carbs=get(self._cols["carbs"]),
            fat=get(self._cols["fat"]),
            fibre=get(self._cols["fibre"]),
        )

    def search_usda(self, food_name: str) -> Optional[NutritionResult]:
        """
        Query USDA FoodData Central and return per-100g macros when available.
        Note: FDC search results are not guaranteed to be per-100g for all items;
        we return the best-effort values present in the response.
        """
        query = str(food_name).strip()
        if not query:
            return None

        load_dotenv(dotenv_path="../.env") 
        api_key = os.getenv("USDA_API_KEY") or os.getenv("FDC_API_KEY") # create api key and add USDA_API_KEY=your_api_key
        payload = {"query": query, "pageSize": 1, "pageNumber": 1}
        params = {"api_key": api_key}

        try:
            r = requests.post(self.usda_url, params=params, json=payload, timeout=self.timeout_s)
            r.raise_for_status()
            data = r.json()
        except Exception as e:
            print(f"[nutrition_db] USDA request failed: {e}")
            return None

        foods = data.get("foods") or []
        if not foods:
            return None

        nutrients = foods[0].get("foodNutrients") or []

        def pick(nutrient_names: Tuple[str, ...]) -> Optional[float]:
            for n in nutrients:
                name = _norm(n.get("nutrientName", ""))
                if any(_norm(x) == name or _norm(x) in name for x in nutrient_names):
                    return _to_float(n.get("value"))
            return None

        # Common USDA nutrient names in search response:
        calories = pick(("energy", "energy kcal", "energy (kcal)"))
        protein = pick(("protein",))
        carbs = pick(("carbohydrate", "carbohydrate by difference", "carbohydrates"))
        fat = pick(("total lipid (fat)", "total lipid", "fat"))
        fibre = pick(("fiber", "fibre", "fiber, total dietary", "dietary fiber"))

        return NutritionResult(
            source="usda",
            calories=calories,
            protein=protein,
            carbs=carbs,
            fat=fat,
            fibre=fibre,
        )

    def get_nutrition(self, food_name: str) -> Optional[NutritionResult]:
        """
        Master nutrition lookup:
        - Normalises Food101-style labels ('french_fries' -> 'french fries')
        - Indian DB first (priority for Indian foods)
        - USDA fallback
        """
        food_name = _normalize_food_label(food_name)
        indian = self.search_indian_db(food_name)
        if indian is not None:
            return indian
        return self.search_usda(food_name)


# Module-level singleton (loaded once on import).
db = NutritionDB()


def search_indian_db(food_name: str) -> Optional[Dict[str, Any]]:
    res = db.search_indian_db(food_name)
    return None if res is None else res.to_public_json()


def search_usda(food_name: str) -> Optional[Dict[str, Any]]:
    res = db.search_usda(food_name)
    return None if res is None else res.to_public_json()


def get_nutrition(food_name: str) -> Optional[Dict[str, Any]]:
    res = db.get_nutrition(food_name)
    return None if res is None else res.to_public_json()