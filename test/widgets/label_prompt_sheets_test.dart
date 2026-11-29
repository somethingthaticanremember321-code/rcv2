import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/widgets/scan/not_found_sheet.dart';
import 'package:yuck/widgets/scan/scan_label_prompt_sheet.dart';
import 'package:yuck/widgets/scan/scan_label_retry_sheet.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('yuck_sheets_test_');
    Hive.init(tempDir.path);
    await Hive.openBox('settings');
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  void usePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets(
      'ScanLabelPromptSheet returns typed actions and meets 48dp button minimums',
      (tester) async {
    usePhoneViewport(tester);
    LabelPromptAction? action;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                action = await ScanLabelPromptSheet.show(
                  context: context,
                  productName: 'Daily Moisturizer',
                  isCosmetic: true,
                );
              },
              child: const Text('Prompt'),
            ),
          ),
        ),
      ),
    );

    // 1. Tap camera option
    await tester.tap(find.text('Prompt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final cameraBtn = find.byKey(const Key('label_prompt_camera_btn'));
    final galleryBtn = find.byKey(const Key('label_prompt_gallery_btn'));
    final estimateBtn = find.byKey(const Key('label_prompt_estimate_btn'));

    expect(tester.getSize(cameraBtn).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(galleryBtn).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(estimateBtn).height, greaterThanOrEqualTo(48));

    await tester.ensureVisible(cameraBtn);
    await tester.tap(cameraBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(action, LabelPromptAction.captureCamera);

    // 2. Tap estimate option
    await tester.tap(find.text('Prompt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.ensureVisible(estimateBtn);
    await tester.tap(estimateBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(action, LabelPromptAction.continueEstimate);
  });

  testWidgets('ScanLabelRetrySheet enforces maxAttempts == 3 cleanly',
      (tester) async {
    usePhoneViewport(tester);
    LabelRetryAction? action;
    int attempt = 1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                action = await ScanLabelRetrySheet.show(
                  context: context,
                  productName: 'Granola Bar',
                  attempt: attempt,
                  maxAttempts: 3,
                );
              },
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );

    // Attempt 1 allows retake and gallery
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('label_retry_camera_btn')), findsOneWidget);
    final galleryRetryBtn = find.byKey(const Key('label_retry_gallery_btn'));
    expect(galleryRetryBtn, findsOneWidget);
    await tester.ensureVisible(galleryRetryBtn);
    await tester.tap(galleryRetryBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(action, LabelRetryAction.pickGallery);

    // Attempt 3 hides retake/gallery buttons cleanly
    attempt = 3;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('label_retry_camera_btn')), findsNothing);
    expect(find.byKey(const Key('label_retry_gallery_btn')), findsNothing);
    final estBtn = find.byKey(const Key('label_retry_estimate_btn'));
    expect(estBtn, findsOneWidget);
    expect(tester.getSize(estBtn).height, greaterThanOrEqualTo(48));
    await tester.ensureVisible(estBtn);
    await tester.tap(estBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(action, LabelRetryAction.useEstimate);
  });

  testWidgets('NotFoundSheet returns typed NotFoundSubmission', (tester) async {
    usePhoneViewport(tester);
    NotFoundSubmission? submission;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  submission = await NotFoundSheet.show(
                    context: context,
                    barcode: '8888888888888',
                  );
                },
                child: const Text('Open Not Found'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Not Found'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Select Beauty category
    await tester.tap(find.text('Beauty'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField).first, 'Cleansing Balm');
    await tester.tap(find.text('Add ingredients (optional)'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'Aqua, Glycerin');

    final submitBtn = find.text('Add and check');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(submission, isNotNull);
    expect(submission!.category, ProductCategory.cosmetic);
    expect(submission!.name, 'Cleansing Balm');
    expect(submission!.ingredients, 'Aqua, Glycerin');
  });
}
