import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../providers/user_provider.dart';
import '../../services/ads_service.dart';
import '../../services/translation_service.dart';
import '../../services/usage_service.dart';
import '../ui/app_sheet.dart';

/// Result returned when [OutOfScansSheet] closes.
enum OutOfScansAction {
  scanGranted,
  openPaywall,
  dismissed,
}

/// Modal sheet shown when a non-Pro user exhausts free or rewarded scans.
///
/// Enforces the strict 5 free + max 5 rewarded ads = 10 total scan ceiling,
/// after which only the hard paywall upgrade CTA is rendered.
class OutOfScansSheet extends ConsumerStatefulWidget {
  final ValueListenable<AdLoadState>? adStateListenable;
  final void Function({
    required Future<void> Function() onRewardEarned,
    required VoidCallback onAdClosed,
    VoidCallback? onAdFailed,
  })? showAdOverride;
  final VoidCallback? onRetryAd;
  final bool? canWatchAdOverride;
  final int? adsWatchedOverride;
  final bool? adsSupportedOverride;

  const OutOfScansSheet({
    super.key,
    this.adStateListenable,
    this.showAdOverride,
    this.onRetryAd,
    this.canWatchAdOverride,
    this.adsWatchedOverride,
    this.adsSupportedOverride,
  });

  static Future<OutOfScansAction> show(BuildContext context) async {
    final result = await AppSheet.show<OutOfScansAction>(
      context: context,
      child: const OutOfScansSheet(),
    );
    return result ?? OutOfScansAction.dismissed;
  }

  @override
  ConsumerState<OutOfScansSheet> createState() => _OutOfScansSheetState();
}

class _OutOfScansSheetState extends ConsumerState<OutOfScansSheet> {
  static const Color _aaEmerald = Color(0xFF157A44);
  static const Color _aaMutedLight = Color(0xFF52525B);
  static const Color _aaMutedDark = Color(0xFFA1A1AA);

  bool _isShowingAd = false;
  bool _rewardGranted = false;
  bool _adFailed = false;

  bool get _adsEnabled =>
      widget.adsSupportedOverride ?? UsageService.adsSupportedOnPlatform;

  @override
  void initState() {
    super.initState();
    if (!_adsEnabled) return;
    final canWatchAd =
        widget.canWatchAdOverride ?? UsageService.canWatchAdForScan();
    if (canWatchAd &&
        widget.adStateListenable == null &&
        AdsService.stateNotifier.value == AdLoadState.idle) {
      AdsService.preloadIfEligible(isPro: false);
    }
  }

  void _handleWatchAd() {
    if (_isShowingAd) return;
    setState(() {
      _isShowingAd = true;
      _rewardGranted = false;
      _adFailed = false;
    });

    final showFn = widget.showAdOverride ?? AdsService.showRewardedAd;
    showFn(
      onRewardEarned: () async {
        final granted = await UsageService.grantAdRewardScan();
        _rewardGranted = granted;
      },
      onAdClosed: () {
        if (!mounted) return;
        setState(() => _isShowingAd = false);
        if (_rewardGranted) {
          Navigator.of(context).pop(OutOfScansAction.scanGranted);
        }
      },
      onAdFailed: () {
        if (!mounted) return;
        setState(() {
          _isShowingAd = false;
          _adFailed = true;
        });
      },
    );
  }

  void _handleRetryAd() {
    setState(() => _adFailed = false);
    (widget.onRetryAd ?? AdsService.retryLoad)();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final adsEnabled = _adsEnabled;
    final canWatchAd = adsEnabled
        ? (widget.canWatchAdOverride ?? UsageService.canWatchAdForScan())
        : false;
    final adsWatched =
        widget.adsWatchedOverride ?? UsageService.getAdsWatchedCount();
    final textPrimary = isDark ? Colors.white : const Color(0xFF18181B);
    final textMuted = isDark ? _aaMutedDark : _aaMutedLight;
    final surfacePill = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE4E4E7);

    final titleKey = !adsEnabled
        ? 'out_of_scans_ios_title'
        : (canWatchAd ? 'out_of_scans_ad_title' : 'out_of_scans_hard_title');
    final descKey = !adsEnabled
        ? 'out_of_scans_ios_subtitle'
        : (canWatchAd ? 'out_of_scans_ad_desc' : 'out_of_scans_hard_desc');
    final ctaKey = !adsEnabled ? 'out_of_scans_ios_btn' : 'btn_get_pro';
    final ctaLabel = TranslationService.tr(lang, ctaKey);
    final badgeColor = (!adsEnabled || canWatchAd)
        ? _aaEmerald
        : const Color(0xFFDC2626);
    final progressText = TranslationService.tr(
      lang,
      'out_of_scans_ad_progress',
    )
        .replaceAll('{used}', '$adsWatched')
        .replaceAll('{max}', '${UsageService.maxRewardedAds}');

    return Semantics(
      container: true,
      label: TranslationService.tr(lang, titleKey),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              canWatchAd
                  ? PhosphorIconsBold.filmSlate
                  : PhosphorIconsBold.crownSimple,
              color: badgeColor,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            TranslationService.tr(lang, titleKey),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            TranslationService.tr(lang, descKey),
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 1.45,
              color: textMuted,
            ),
          ),
          if (adsEnabled && UsageService.maxRewardedAds > 0) ...[
            const SizedBox(height: 18),
            _buildAdProgressMeter(
              adsWatched: adsWatched,
              total: UsageService.maxRewardedAds,
              progressText: progressText,
              surfacePill: surfacePill,
              textMuted: textMuted,
            ),
          ],
          const SizedBox(height: 20),
          if (adsEnabled && canWatchAd) ...[
            ValueListenableBuilder<AdLoadState>(
              valueListenable:
                  widget.adStateListenable ?? AdsService.stateNotifier,
              builder: (context, adState, _) => _buildWatchAdSection(
                lang: lang,
                adState: adState,
                isDark: isDark,
                textPrimary: textPrimary,
                textMuted: textMuted,
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            child: Semantics(
              button: true,
              label: ctaLabel,
              child: Material(
                color: canWatchAd
                    ? (isDark ? Colors.white : const Color(0xFF18181B))
                    : _aaEmerald,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: const Key('out_of_scans_get_pro_btn'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: _isShowingAd
                      ? null
                      : () => Navigator.of(context)
                          .pop(OutOfScansAction.openPaywall),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            PhosphorIconsBold.crown,
                            size: 18,
                            color: canWatchAd && isDark
                                ? const Color(0xFF18181B)
                                : Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              ctaLabel,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: canWatchAd && isDark
                                    ? const Color(0xFF18181B)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildAdProgressMeter({
    required int adsWatched,
    required int total,
    required String progressText,
    required Color surfacePill,
    required Color textMuted,
  }) {
    return Column(
      children: [
        Row(
          children: List.generate(total, (index) {
            final used = index < adsWatched;
            return Expanded(
              child: Container(
                key: Key('ad_meter_pill_$index'),
                height: 8,
                margin: EdgeInsets.only(right: index < total - 1 ? 6 : 0),
                decoration: BoxDecoration(
                  color: used ? _aaEmerald : surfacePill,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Text(
          progressText,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildWatchAdSection({
    required String lang,
    required AdLoadState adState,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    if (_isShowingAd || adState == AdLoadState.loading) {
      return SizedBox(
        width: double.infinity,
        child: Material(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE4E4E7),
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      TranslationService.tr(lang, 'out_of_scans_ad_loading'),
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_adFailed ||
        adState == AdLoadState.unavailable ||
        adState == AdLoadState.idle) {
      return SizedBox(
        width: double.infinity,
        child: Material(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFF4F4F5),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: const Key('out_of_scans_retry_ad_btn'),
            borderRadius: BorderRadius.circular(16),
            onTap: _handleRetryAd,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      PhosphorIconsBold.arrowClockwise,
                      size: 18,
                      color: textPrimary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        TranslationService.tr(lang, 'out_of_scans_ad_retry'),
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: Semantics(
        button: true,
        label: TranslationService.tr(lang, 'out_of_scans_watch_ad_btn'),
        child: Material(
          color: _aaEmerald,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: const Key('out_of_scans_watch_ad_btn'),
            borderRadius: BorderRadius.circular(16),
            onTap: _handleWatchAd,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      PhosphorIconsBold.playCircle,
                      size: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        TranslationService.tr(
                          lang,
                          'out_of_scans_watch_ad_btn',
                        ),
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
