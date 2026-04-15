import os
import sys
from typing import Any, Dict, Tuple

import requests


BASE_URL = os.getenv("FOODSENSE_API", "http://localhost:5000")


def _post_file(url: str, field: str, path: str, content_type: str) -> Tuple[int, Dict[str, Any]]:
    with open(path, "rb") as f:
        files = {field: (os.path.basename(path), f, content_type)}
        r = requests.post(url, files=files, timeout=60)
        try:
            return r.status_code, r.json()
        except Exception:
            return r.status_code, {"raw": r.text}


def test_predict() -> bool:
    sample = os.getenv("SAMPLE_IMAGE", os.path.join("samples", "sample.jpg"))
    if not os.path.exists(sample):
        print(f"[predict] FAIL: sample image not found at {sample}")
        return False

    code, body = _post_file(f"{BASE_URL}/predict", "image", sample, "image/jpeg")
    print("[predict] response:", code, body)
    ok = code == 200 and "food" in body
    print("[predict]", "PASS" if ok else "FAIL")
    return ok


def test_voice() -> bool:
    sample = os.getenv("SAMPLE_AUDIO", os.path.join("samples", "sample.wav"))
    if not os.path.exists(sample):
        print(f"[voice] FAIL: sample audio not found at {sample}")
        return False

    code, body = _post_file(f"{BASE_URL}/voice", "audio", sample, "audio/wav")
    print("[voice] response:", code, body)
    ok = code == 200 and "items" in body and "total" in body
    print("[voice]", "PASS" if ok else "FAIL")
    return ok


if __name__ == "__main__":
    ok1 = test_predict()
    ok2 = test_voice()
    if ok1 and ok2:
        sys.exit(0)
    sys.exit(1)

