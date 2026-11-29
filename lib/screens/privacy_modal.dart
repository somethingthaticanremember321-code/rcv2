import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class PrivacyModal extends StatelessWidget {
  const PrivacyModal({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF18181B);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF71717A);

    return Material(
      color: Colors.transparent,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxHeight: 650),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE4E1D8),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Terms & Privacy',
                style: GoogleFonts.outfit(
                  color: textColor,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSection(
                        '1. No Medical Advice',
                        'The information provided by Yuck, including AI-generated analysis and ingredient flags, is for informational purposes only. It is NOT a substitute for professional medical advice. Always consult a physician before changing your diet or lifestyle based on AI suggestions.',
                        textColor,
                        subTextColor,
                      ),
                      _buildSection(
                        '2. AI-Generated Content',
                        'This app uses generative AI (DeepSeek) to provide analysis. AI can produce factual errors. We accept zero liability for harm arising from reliance on AI text. By using the app, you acknowledge AI is experimental and fallible.',
                        textColor,
                        subTextColor,
                      ),
                      _buildSection(
                        '3. The "Toxin Shield" Disclaimer',
                        'The "Toxin Shield" matches ingredients based on OCR text parsing. A match does not legally imply a product is toxic or lethal. We are not responsible for health outcomes related to product consumption.',
                        textColor,
                        subTextColor,
                      ),
                      _buildSection(
                        '4. Data & Analytics',
                        'We collect anonymous usage analytics (Firebase Analytics & PostHog), crash reports (Firebase Crashlytics), and purchase entitlement verification (RevenueCat). Your scan history is stored locally on your device. We never sell personal data.',
                        textColor,
                        subTextColor,
                      ),
                      _buildSection(
                        '5. Subscriptions & Billing',
                        'New installs include 5 ad-free initial scans plus up to 5 optional rewarded-ad scans. Monthly and Annual Yuck Pro subscriptions auto-renew unless canceled at least 24 hours before period end in your Apple ID or Google Play settings. Billing and refunds are handled by Apple or Google.',
                        textColor,
                        subTextColor,
                      ),
                      _buildSection(
                        '6. Acceptable Use',
                        'Automated scraping, bypassing scan quotas or API rate limits, and submitting abusive requests are prohibited.',
                        textColor,
                        subTextColor,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                            onPressed: () => launchUrl(
                              Uri.parse('https://yuck-5e75e.web.app/terms'),
                              mode: LaunchMode.externalApplication,
                            ),
                            child: Text(
                              'Read Full Terms (Web)',
                              style: GoogleFonts.outfit(
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                            onPressed: () => launchUrl(
                              Uri.parse('https://yuck-5e75e.web.app/privacy'),
                              mode: LaunchMode.externalApplication,
                            ),
                            child: Text(
                              'Privacy Policy (Web)',
                              style: GoogleFonts.outfit(
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () {
                    Hive.box('settings').put('privacyAccepted', true);
                    Navigator.pop(context);
                  },
                  child: Text(
                    'I Accept Terms & Conditions',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content, Color textColor, Color subTextColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.outfit(
              color: textColor,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: GoogleFonts.outfit(
              color: subTextColor,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

