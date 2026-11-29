import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'translation_service.dart';

class ShareService {
  static const String webUrl = 'https://yuck-5e75e.web.app/';

  /// Builds a clean, localized viral share caption without raw emojis.
  static String buildShareCaption({
    required String productName,
    int? score,
    String? brand,
    String lang = 'en',
  }) {
    final brandPart =
        (brand != null && brand.trim().isNotEmpty) ? ' (${brand.trim()})' : '';
    final productLabel = '$productName$brandPart';

    if (score != null) {
      final clamped = score.clamp(0, 100);
      final captionKey =
          clamped >= 70 ? 'share_card_caption_clean' : 'share_card_caption_bad';
      final localized = TranslationService.tr(lang, captionKey)
          .replaceAll('{score}', '$clamped');
      return '$productLabel — $localized';
    }

    final footer = TranslationService.tr(lang, 'share_cta_footer');
    return '$productLabel — $footer: $webUrl';
  }

  /// Captures a RepaintBoundary and shares it via SharePlus.
  static Future<void> shareScareCard(
    GlobalKey repaintKey,
    String productName, {
    int? score,
    String lang = 'en',
  }) async {
    try {
      final boundary =
          repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();

      if (pngBytes != null) {
        final directory = await getTemporaryDirectory();
        final imagePath =
            '${directory.path}/yuck_share_${DateTime.now().millisecondsSinceEpoch}.png';
        final file = File(imagePath);
        await file.writeAsBytes(pngBytes);

        final caption = buildShareCaption(
          productName: productName,
          score: score,
          lang: lang,
        );

        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(imagePath)],
            text: caption,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error sharing scare card: $e');
    }
  }

  /// Shares product verdict summary as formatted text.
  static Future<void> shareProductText({
    required String productName,
    required int score,
    String? brand,
    String lang = 'en',
  }) async {
    try {
      final text = buildShareCaption(
        productName: productName,
        score: score,
        brand: brand,
        lang: lang,
      );
      await SharePlus.instance.share(
        ShareParams(text: text),
      );
    } catch (e) {
      debugPrint('Error sharing product text: $e');
    }
  }
}
