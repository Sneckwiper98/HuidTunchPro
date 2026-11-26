import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'about_dialog.dart';

class BrandingFooter extends StatelessWidget {
  const BrandingFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bgDark,
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Left: Owner Logo & Name
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.6), width: 1),
                  ),
                  child: ClipOval(
                    child: Image.asset(AppBranding.developerLogoPath, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Powered by ${AppBranding.ownerName}',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(width: 20),

            // Center Contact & Email
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.call, size: 13, color: AppColors.goldAccent),
                SizedBox(width: 4),
                Text(
                  AppBranding.contactNumber,
                  style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                ),
                SizedBox(width: 16),
                Icon(Icons.mail, size: 13, color: AppColors.goldAccent),
                SizedBox(width: 4),
                Text(
                  AppBranding.email,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(width: 20),

            // Right: Version & About Pill
            InkWell(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => const ISecureAboutDialog(),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 13, color: AppColors.primaryGold),
                    SizedBox(width: 4),
                    Text(
                      'About & Support',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
