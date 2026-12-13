import 'package:flutter/material.dart';
import 'package:permission_scanner/services/permission_scanner_service.dart';
import 'package:permission_scanner/utils/app_colors.dart';
import 'package:permission_scanner/widgets/social_media_button.dart';
import 'package:url_launcher/url_launcher.dart';

const String playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.ahsmobilelabs.permissionScanner.opensoucre';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _launchUrl(BuildContext context, String urlString) async {
    final uri = Uri.parse(urlString);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link')),
        );
      }
    }
  }

  Future<void> _shareApp() async {
    await PermissionScannerService().shareText(
      title: 'Permission Scanner',
      text:
          'Check what permissions and trackers your Android apps use — 100% offline and open source:\n$playStoreUrl',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          _buildIdentityHeader(context, colors),
          const SizedBox(height: 24),
          _buildSection(
            colors: colors,
            title: 'About',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Permission Scanner is an open-source, offline Android tool that inspects declared permissions, tracker SDKs, and background behaviors on your device.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: colors.textMedium,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'All analysis runs locally on your phone with zero telemetry or network tracking.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: colors.textLight,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSection(
            colors: colors,
            title: 'Capabilities',
            child: Column(
              children: [
                _specRow(
                  colors,
                  icon: Icons.manage_search_rounded,
                  label: 'Complete scan',
                  detail: 'Installed apps and pre-install APKs',
                ),
                Divider(height: 1, color: colors.divider),
                _specRow(
                  colors,
                  icon: Icons.radar_rounded,
                  label: 'Risk & tracker audit',
                  detail: 'Detects sensitive combos and embedded SDKs',
                ),
                Divider(height: 1, color: colors.divider),
                _specRow(
                  colors,
                  icon: Icons.verified_user_outlined,
                  label: 'Justification check',
                  detail: 'Match permissions against features you use',
                ),
                Divider(height: 1, color: colors.divider),
                _specRow(
                  colors,
                  icon: Icons.menu_book_rounded,
                  label: 'Permission library',
                  detail: 'Plain-language Android permission reference',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSection(
            colors: colors,
            title: 'Connect',
            child: Column(
              children: const [
                SocialMediaButton(
                  label: 'Email · ahsmobilelabs@gmail.com',
                  icon: Icons.mail_outline_rounded,
                  url: 'mailto:ahsmobilelabs@gmail.com',
                ),
                SizedBox(height: 8),
                SocialMediaButton(
                  label: 'Website · ahsmobilelabs.website',
                  icon: Icons.language_rounded,
                  url: 'https://ahsmobilelabs.website/',
                ),
                SizedBox(height: 8),
                SocialMediaButton(
                  label: 'GitHub · AHS-Mobile-Labs/Permission_Scanner',
                  icon: Icons.code_rounded,
                  url: 'https://github.com/AHS-Mobile-Labs/Permission_Scanner',
                ),
                SizedBox(height: 8),
                SocialMediaButton(
                  label: 'YouTube · @AHSMobileLabs',
                  icon: Icons.play_circle_outline_rounded,
                  url: 'https://www.youtube.com/@AHSMobileLabs',
                ),
                SizedBox(height: 8),
                SocialMediaButton(
                  label: 'Instagram · @ahsmobilelabs',
                  icon: Icons.camera_alt_outlined,
                  url: 'https://instagram.com/ahsmobilelabs',
                ),
                SizedBox(height: 8),
                SocialMediaButton(
                  label: 'X · @ahsmobilelabs',
                  icon: Icons.alternate_email_rounded,
                  url: 'https://twitter.com/ahsmobilelabs',
                ),
                SizedBox(height: 8),
                SocialMediaButton(
                  label: 'Linktree · /ahsmobilelabs',
                  icon: Icons.link_rounded,
                  url: 'https://linktr.ee/ahsmobilelabs',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSection(
            colors: colors,
            title: 'Quick access',
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.divider),
                  ),
                  child: Image.asset(
                    'asset/icon/qr_linktree.png',
                    width: 96,
                    height: 96,
                    fit: BoxFit.contain,
                    semanticLabel: 'Linktree QR code',
                    errorBuilder: (_, _, _) => Icon(
                      Icons.qr_code_2_rounded,
                      size: 64,
                      color: colors.textLight,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Scan to open all links',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Opens the AHS Mobile Labs Linktree directory on another device',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: colors.textLight,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSection(
            colors: colors,
            title: 'Legal & resources',
            child: Column(
              children: [
                _linkRow(
                  colors,
                  label: 'Privacy policy',
                  onTap: () => _launchUrl(
                    context,
                    'https://github.com/AHS-Mobile-Labs/Permission_Scanner/blob/main/privacypolicy.txt',
                  ),
                ),
                Divider(height: 1, color: colors.divider),
                _linkRow(
                  colors,
                  label: 'MIT license',
                  onTap: () => _launchUrl(
                    context,
                    'https://github.com/AHS-Mobile-Labs/Permission_Scanner/blob/main/LICENSE',
                  ),
                ),
                Divider(height: 1, color: colors.divider),
                _linkRow(
                  colors,
                  label: 'Report an issue',
                  onTap: () => _launchUrl(
                    context,
                    'https://github.com/AHS-Mobile-Labs/Permission_Scanner/issues',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'AHS Mobile Labs · MIT License · On-device privacy audit',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: colors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityHeader(BuildContext context, AppPalette colors) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.divider),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.asset(
                    'asset/icon/Permission Scanner.png',
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    semanticLabel: 'Permission Scanner app icon',
                    errorBuilder: (_, _, _) => Icon(
                      Icons.shield_outlined,
                      size: 32,
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Permission Scanner',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: colors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Version 1.0.5 (Build 6)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: colors.textLight,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Understand what your apps ask for, without sending data off your device.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: colors.textMedium,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _shareApp,
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Share app'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _launchUrl(context, playStoreUrl),
                  icon: const Icon(Icons.star_outline_rounded, size: 18),
                  label: const Text('Rate app'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.textDark,
                    side: BorderSide(color: colors.divider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required AppPalette colors,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _specRow(
    AppPalette colors, {
    required IconData icon,
    required String label,
    required String detail,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Icon(icon, size: 18, color: colors.textMedium),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: colors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: colors.textLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _linkRow(
    AppPalette colors, {
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.textDark,
                ),
              ),
            ),
            Icon(
              Icons.arrow_outward_rounded,
              size: 16,
              color: colors.textLight,
            ),
          ],
        ),
      ),
    );
  }
}
