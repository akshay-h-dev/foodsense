import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/firestore_service.dart';
import '../widgets/bottom_nav.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  static const List<Map<String, dynamic>> products = [
    {
      "name": "Whey (2kg)",
      "originalPrice": 3000,
      "discountedPrice": 2491,
      "points": 500,
      "code": "WHEY20OFF",
      "image": "https://i.mscwlns.co/media/misc/pdp_rcl/whey-protein-2/1-kg-pack_4y60o6.jpg?tr=w-1080,c-at_max",
      "category": "Supplements"
    },
    {
      "name": "Multivitamin Pack",
      "originalPrice": 1300,
      "discountedPrice": 1140,
      "points": 300,
      "code": "VITA10OFF",
      "image": "https://imgs.search.brave.com/EK4B2iMzV9gyDGeWABWe6_Z9S_eI9OujmeX2p7Zzg_E/rs:fit:860:0:0:0/g:ce/aHR0cHM6Ly9tLm1l/ZGlhLWFtYXpvbi5j/b20vaW1hZ2VzL0kv/NzFZb3ltS25DUkwu/anBn",
      "category": "Health"
    },
    {
      "name": "Natural Peanut Butter",
      "originalPrice": 649,
      "discountedPrice": 499,
      "points": 150,
      "code": "NUTTY50",
      "image": "https://imgs.search.brave.com/yFk6Sb2v3sXjjJNAqzMJNjw6FicL4yzJQbodjDN4Az4/rs:fit:860:0:0:0/g:ce/aHR0cHM6Ly9ydWtt/aW5pbTIuZmxpeGNh/cnQuY29tL2ltYWdl/LzI4MC8zNzAveGlm/MHEvamFtLXNwcmVh/ZC96L2wvYy81MTAt/YWxsLW5hdHVyYWwt/aGlnaC1wcm90ZWlu/LXBlYW51dC1idXR0/ZXItY3JlYW15LXR1/Yi0xLW51dC1vcmln/aW5hbC1pbWFoZ2hk/eHFkeXhtOW1kLmpw/ZWc_cT04MA",
      "category": "Nutrition"
    },
    {
      "name": "Pre-Workout Blast",
      "originalPrice": 1400,
      "discountedPrice": 1060,
      "points": 400,
      "code": "PUMP15",
      "image": "https://imgs.search.brave.com/Dq2aVyDYReFdYNsWpZACL-iXjDlS_NWRCheDVMwwRws/rs:fit:860:0:0:0/g:ce/aHR0cHM6Ly81Lmlt/aW1nLmNvbS9kYXRh/NS9TRUxMRVIvRGVm/YXVsdC8yMDIzLzMv/Mjk1MTIyMzA5L1VT/L0VUL0JPLzE4NjUz/MDU4NS9ibGFzdC1w/cmUtd29ya291dC0t/MTAwMHgxMDAwLmpw/ZWc",
      "category": "Supplements"
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Reward Shop', style: AppTextStyles.heading2),
        elevation: 0,
      ),
      bottomNavigationBar: const BottomNav(currentIndex: 4),
      body: StreamBuilder<int>(
        stream: FirestoreService.instance.streamPoints(),
        builder: (context, snap) {
          final points = snap.data ?? 0;

          return CustomScrollView(
            slivers: [
              // 💳 User Points Balance Card
              SliverToBoxAdapter(
                child: _buildBalanceHeader(points),
              ),

              // 🛍️ Discount Grid
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.65, // Taller to fit price info
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildProductCard(context, products[index], points),
                    childCount: products.length,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBalanceHeader(int points) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.textDark,
          borderRadius: BorderRadius.circular(24),
          image: const DecorationImage(
            image: NetworkImage("https://www.transparenttextures.com/patterns/carbon-fibre.png"),
            opacity: 0.1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.stars, color: AppColors.carbs, size: 20),
                const SizedBox(width: 8),
                Text("LOYALTY POINTS", style: AppTextStyles.caption.copyWith(color: Colors.white70, letterSpacing: 1.2)),
              ],
            ),
            const SizedBox(height: 8),
            Text("$points", style: AppTextStyles.heading1.copyWith(color: Colors.white, fontSize: 36)),
            Text("Use your points to unlock exclusive discounts", style: AppTextStyles.caption.copyWith(color: Colors.white60)),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, Map<String, dynamic> p, int userPoints) {
    final int cost = p["points"];
    final bool canBuy = userPoints >= cost;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image with Error Handling
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Image.network(
                p["image"],
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppColors.surfaceAlt,
                  child: const Icon(Icons.image_not_supported, color: AppColors.textLight),
                ),
              ),
            ),
          ),
          
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p["category"], style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(p["name"], style: AppTextStyles.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  
                  const Spacer(),

                  // Pricing UI
                  Row(
                    children: [
                      Text("${p['originalPrice']}", style: AppTextStyles.caption.copyWith(decoration: TextDecoration.lineThrough)),
                      const SizedBox(width: 6),
                      Text("${p['discountedPrice']}", style: AppTextStyles.heading3.copyWith(color: AppColors.primary)),
                    ],
                  ),

                  const SizedBox(height:8),
                  
                  // Redeem Button with Point Cost
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: canBuy ? () => _handleRedeem(context, p) : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canBuy ? AppColors.textDark : AppColors.border,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 0,
                      ),
                      child: Text(
                        canBuy ? "Unlock for $cost pts" : "Need $cost pts", 
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleRedeem(BuildContext context, Map<String, dynamic> p) async {
    // Standard snackbar with a little more "pop"
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Unlocking ${p['name']}..."),
        duration: const Duration(seconds: 1),
      ),
    );

    await FirestoreService.instance.deductPoints(p["points"]);
    await Clipboard.setData(ClipboardData(text: p["code"]));

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: AppColors.primary, size: 64),
            const SizedBox(height: 16),
            Text("Discount Unlocked!", style: AppTextStyles.heading2),
            const SizedBox(height: 8),
            Text("Your promo code has been copied to your clipboard.", textAlign: TextAlign.center, style: AppTextStyles.bodyMid),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Text(p["code"], style: AppTextStyles.heading2.copyWith(color: AppColors.primaryDark, letterSpacing: 2)),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                child: const Text("Awesome!"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}