import 'dart:io';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../navigation.dart';

class DescribeScreen extends StatefulWidget {
  final File? image; // ✅ Accept the image from ScanFoodScreen

  const DescribeScreen({super.key, this.image});

  @override
  State<DescribeScreen> createState() => _DescribeScreenState();
}

class _DescribeScreenState extends State<DescribeScreen> {
  final _ctrl = TextEditingController();
  bool _loading = false;

  Future<void> _submit() async {
    if (_ctrl.text.isEmpty) return;

    setState(() => _loading = true);

    await FirestoreService.instance.addPoints(10); // Reward for helping the AI

    setState(() => _loading = false);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("🎉 +10 points earned!"),
        behavior: SnackBarBehavior.floating,
      ),
    );

    goToDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.textDark, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Help Identify', style: AppTextStyles.heading2),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 📸 Image Preview Section
            if (widget.image != null)
              Container(
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.file(widget.image!, fit: BoxFit.cover),
                ),
              )
            else
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(Icons.no_photography_outlined, size: 50, color: AppColors.textLight),
              ),

            const SizedBox(height: 32),

            // 📝 Guidance and Header
            Text("Food Not Recognized", style: AppTextStyles.heading2),
            const SizedBox(height: 8),
            Text(
              "We couldn't identify this item. Name it to help our ML learn and earn 10 reward points!",
              style: AppTextStyles.bodyMid,
            ),

            const SizedBox(height: 32),

            // 🏷️ Styled Name Input
            TextField(
              controller: _ctrl,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                hintText: "What are you eating?",
                hintStyle: AppTextStyles.caption,
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
            ),

            const SizedBox(height: 40),

            // 💰 Themed Submission Button
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.stars_rounded, color: Colors.white),
                        const SizedBox(width: 8),
                        Text("Submit & Earn 10 Points", style: AppTextStyles.buttonText),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}