import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../data/additive_risk.dart';
import '../data/cosmetic_risk.dart';
import '../data/verified_swaps_database.dart';
import '../models/cached_product.dart';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../models/scan_item.dart';
import '../providers/user_provider.dart';
import 'ai_gateway.dart';
import 'ai_service.dart';
import 'analytics_service.dart';
import 'label_ocr_service.dart';
import 'product_lookup_service.dart';
import 'scoring_service.dart';
import 'storage_service.dart';
import 'usage_service.dart';

enum ScanStatus {
  idle,
  lookingUp,
  needsLabelScan,
  capturingLabel,
  scored,
  enriched,
  notFound,
  outOfScans,
  error,
}

class PendingManualLookup {
  final String name;
  final ProductCategory category;
  final String? ingredients;

  const PendingManualLookup({
    required this.name,
    required this.category,
    this.ingredients,
  });
}

class ScanState {
  final ScanStatus status;
  final String? barcode;
  final ProductFacts? facts;
  final ProductVerdict? verdict;
  final String? errorMessage;
  final bool isOffline;
  final bool isEnriching;

  const ScanState({
    this.status = ScanStatus.idle,
    this.barcode,
    this.facts,
    this.verdict,
    this.errorMessage,
    this.isOffline = false,
    this.isEnriching = false,
  });

  bool get hasResult => facts != null && verdict != null;

  ScanState copyWith({
    ScanStatus? status,
    String? barcode,
    ProductFacts? facts,
    ProductVerdict? verdict,
    String? errorMessage,
    bool? isOffline,
    bool? isEnriching,
  }) {
    return ScanState(
      status: status ?? this.status,
      barcode: barcode ?? this.barcode,
      facts: facts ?? this.facts,
      verdict: verdict ?? this.verdict,
      errorMessage: errorMessage ?? this.errorMessage,
      isOffline: isOffline ?? this.isOffline,
      isEnriching: isEnriching ?? this.isEnriching,
    );
  }
}

class ScanController extends StateNotifier<ScanState> {
  final Ref ref;
  int _activeOperationId = 0;
  String? _pendingBarcode;
  PendingManualLookup? _pendingManualLookup;

  ScanController(this.ref) : super(const ScanState());

  void reset() {
    _activeOperationId++;
    _pendingBarcode = null;
    _pendingManualLookup = null;
    state = const ScanState();
  }

  /// Marks that the UI is actively capturing the back label (prevents sheet re-triggers).
  void beginLabelCapture() {
    if (state.status == ScanStatus.needsLabelScan) {
      state = state.copyWith(status: ScanStatus.capturingLabel);
    }
  }

  /// Reverts from capturingLabel back to needsLabelScan when prompt needs recovery.
  void cancelLabelCapture() {
    if (state.status == ScanStatus.capturingLabel) {
      state = state.copyWith(status: ScanStatus.needsLabelScan);
    }
  }

  /// Retries whatever scan or manual lookup triggered [ScanStatus.outOfScans]
  /// after an ad reward or Pro subscription is granted.
  Future<bool> retryPendingAfterAdGrant() async {
    final pendingBarcode = _pendingBarcode;
    final pendingManual = _pendingManualLookup;
    _pendingBarcode = null;
    _pendingManualLookup = null;

    if (pendingBarcode != null && pendingBarcode.isNotEmpty) {
      await scanBarcode(pendingBarcode);
      return true;
    }
    if (pendingManual != null) {
      await manualLookup(
        pendingManual.name,
        category: pendingManual.category,
        ingredients: pendingManual.ingredients,
      );
      return true;
    }
    return false;
  }

  /// Process a scanned barcode:
  /// 1. Check scan limits (out of scans modal)
  /// 2. Fast lookup: Database / Offline DB / Open Facts
  /// 3. Score instantly if facts exist -> `ScanStatus.scored`
  /// 4. Background enrichment via AI -> `ScanStatus.enriched`
  Future<void> scanBarcode(String rawBarcode) async {
    final barcode = rawBarcode.trim();
    if (barcode.isEmpty) return;

    final userPlan = ref.read(userPlanProvider);
    if (!UsageService.canScan(userPlan != UserPlan.free, barcode: barcode)) {
      _pendingBarcode = barcode;
      _pendingManualLookup = null;
      state = ScanState(status: ScanStatus.outOfScans, barcode: barcode);
      return;
    }

    _pendingBarcode = null;
    _pendingManualLookup = null;
    final opId = ++_activeOperationId;

    state = ScanState(status: ScanStatus.lookingUp, barcode: barcode);

    try {
      final lookupResult = await ProductLookupService.lookupBarcode(barcode);
      if (!mounted || opId != _activeOperationId) return;

      if (lookupResult['networkError'] == true) {
        AnalyticsService.logScanFailure('network_error');
        state = ScanState(
          status: ScanStatus.error,
          barcode: barcode,
          isOffline: true,
          errorMessage: 'offline_title',
        );
        return;
      }

      if (lookupResult['found'] != true) {
        AnalyticsService.logScanFailure('not_found');
        state = ScanState(
          status: ScanStatus.notFound,
          barcode: barcode,
        );
        return;
      }

      ProductFacts? initialFacts;
      ProductVerdict? initialVerdict;
      if (lookupResult['product_facts'] is ProductFacts) {
        initialFacts = lookupResult['product_facts'] as ProductFacts;
      } else if (lookupResult['result'] is Map &&
          lookupResult['result']['product_facts'] is ProductFacts) {
        initialFacts = lookupResult['result']['product_facts'] as ProductFacts;
      }

      if (lookupResult['product_verdict'] is ProductVerdict) {
        initialVerdict = lookupResult['product_verdict'] as ProductVerdict;
      } else if (lookupResult['result'] is Map &&
          lookupResult['result']['product_verdict'] is ProductVerdict) {
        initialVerdict =
            lookupResult['result']['product_verdict'] as ProductVerdict;
      }

      final productName = lookupResult['name']?.toString() ?? 'Unknown';
      final brand = lookupResult['brand']?.toString() ?? '';
      final imageUrl = lookupResult['imageUrl'] as String?;
      final ingredients = lookupResult['ingredients']?.toString() ?? '';
      final bool isCosmetic = lookupResult['isCosmetic'] == true ||
          ProductLookupService.isLikelyCosmetic(productName);

      if (initialFacts == null) {
        final sugarG = (lookupResult['sugar_g'] as num?)?.toDouble() ??
            (lookupResult['result'] is Map
                ? (lookupResult['result']['sugar_g'] as num?)?.toDouble()
                : null);
        final satFatG = (lookupResult['sat_fat_g'] as num?)?.toDouble() ??
            (lookupResult['result'] is Map
                ? (lookupResult['result']['sat_fat_g'] as num?)?.toDouble()
                : null);
        final sodiumMg = (lookupResult['sodium_mg'] as num?)?.toDouble() ??
            (lookupResult['result'] is Map
                ? (lookupResult['result']['sodium_mg'] as num?)?.toDouble()
                : null);
        final calories = (lookupResult['calories'] as num?)?.toDouble() ??
            (lookupResult['result'] is Map
                ? (lookupResult['result']['calories'] as num?)?.toDouble()
                : null);
        final saltG = (lookupResult['salt_g'] as num?)?.toDouble() ??
            (sodiumMg != null ? (sodiumMg / 1000.0) * 2.5 : null);

        final hasNutrition = calories != null ||
            sugarG != null ||
            satFatG != null ||
            saltG != null;
        final nutrition = hasNutrition
            ? NutritionPer100(
                kcal: calories,
                sugarG: sugarG,
                satFatG: satFatG,
                saltG: saltG,
              )
            : null;

        final additives = isCosmetic
            ? const <AdditiveFact>[]
            : AdditiveDatabase.extractAdditives(ingredients);

        initialFacts = ProductFacts(
          name: productName,
          brand: brand,
          barcode: barcode,
          imageUrl: imageUrl,
          category:
              isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
          nutrition: nutrition,
          additives: additives,
          novaGroup:
              isCosmetic ? null : (additives.isNotEmpty ? 4 : (hasNutrition ? 3 : null)),
          ingredientsText: ingredients,
          cosmeticIngredients: isCosmetic
              ? ingredients
                  .split(RegExp(r'[,;]'))
                  .map((s) => CosmeticDatabase.evaluateIngredient(s.trim()))
                  .toList()
              : const [],
          sources: {
            'name': FactSource.database,
            if (ingredients.isNotEmpty) 'ingredients': FactSource.database,
            if (hasNutrition) 'nutrition': FactSource.database,
          },
        );
      }

      initialVerdict ??= isCosmetic
          ? ScoringService.scoreCosmetic(initialFacts)
          : ScoringService.scoreFood(initialFacts);

      if (!isCosmetic && initialVerdict.alternatives.isEmpty) {
        final verified = VerifiedSwapsDatabase.findSwapsFor(productName);
        if (verified.isNotEmpty) {
          initialVerdict = ProductVerdict(
            score: initialVerdict.score,
            verdict: initialVerdict.verdict,
            negatives: initialVerdict.negatives,
            positives: initialVerdict.positives,
            overview: initialVerdict.overview,
            roast: initialVerdict.roast,
            alternatives: verified.map((v) => v.toAlternative()).toList(),
            breakdown: initialVerdict.breakdown,
            keyTakeaways: initialVerdict.keyTakeaways,
            hasEstimates: initialVerdict.hasEstimates,
            isCosmetic: initialVerdict.isCosmetic,
            servingSizeText: initialVerdict.servingSizeText,
          );
        }
      }

      if (initialFacts.isDataIncomplete) {
        AnalyticsService.logScanSuccess(barcode);
        state = ScanState(
          status: ScanStatus.needsLabelScan,
          barcode: barcode,
          facts: initialFacts,
          verdict: initialVerdict,
        );
        return;
      }

      await UsageService.incrementScanCount(barcode: barcode);
      if (!mounted || opId != _activeOperationId) return;

      AnalyticsService.logScanSuccess(barcode);
      AnalyticsService.logScanResultShown(barcode, initialVerdict.score);
      state = ScanState(
        status: ScanStatus.scored,
        barcode: barcode,
        facts: initialFacts,
        verdict: initialVerdict,
        isEnriching: true,
      );

      _logScanHistory(initialFacts, initialVerdict);

      await _enrichWithAI(
        opId,
        barcode,
        initialFacts,
        initialVerdict,
        isCosmetic,
        ingredients,
      );
    } catch (e) {
      debugPrint('ScanController error: $e');
      if (!mounted || opId != _activeOperationId) return;
      state = ScanState(
        status: ScanStatus.error,
        barcode: barcode,
        errorMessage: e.toString(),
      );
    }
  }

  /// Continues with estimate when user skips label scan
  Future<void> continueWithEstimate(
    ProductFacts facts,
    ProductVerdict verdict,
  ) async {
    final opId = ++_activeOperationId;
    await UsageService.incrementScanCount(barcode: facts.barcode);
    if (!mounted || opId != _activeOperationId) return;
    state = ScanState(
      status: ScanStatus.scored,
      barcode: facts.barcode,
      facts: facts,
      verdict: verdict,
      isEnriching: true,
    );
    _logScanHistory(facts, verdict);
    await _enrichWithAI(
      opId,
      facts.barcode,
      facts,
      verdict,
      facts.category == ProductCategory.cosmetic,
      facts.ingredientsText,
    );
  }

  /// Enriches product facts using extracted on-device label OCR text
  Future<void> enrichWithLabelOCR(
    String barcode,
    LabelOcrResult ocrResult,
    ProductFacts baseFacts,
  ) async {
    final opId = ++_activeOperationId;
    final isCosmetic = baseFacts.category == ProductCategory.cosmetic;
    final extractedIngredients = ocrResult.ingredients ?? ocrResult.rawText;
    final mergedNutrition = ocrResult.nutrition ?? baseFacts.nutrition;
    final mergedAdditives = isCosmetic
        ? const <AdditiveFact>[]
        : AdditiveDatabase.extractAdditives(extractedIngredients);

    final parsedCosmeticIngredients = isCosmetic
        ? extractedIngredients
            .split(RegExp(r'[,;\n]+'))
            .map((s) => s.trim())
            .where((s) => s.length >= 2)
            .map(CosmeticDatabase.evaluateIngredient)
            .toList()
        : const <CosmeticIngredientFact>[];
    final mergedCosmeticIngredients = isCosmetic
        ? (parsedCosmeticIngredients.isNotEmpty
            ? parsedCosmeticIngredients
            : baseFacts.cosmeticIngredients)
        : const <CosmeticIngredientFact>[];

    final mergedFacts = ProductFacts(
      name: baseFacts.name,
      brand: baseFacts.brand,
      barcode: barcode,
      imageUrl: baseFacts.imageUrl,
      category: baseFacts.category,
      nutrition: mergedNutrition,
      ingredientsText: extractedIngredients,
      additives:
          mergedAdditives.isNotEmpty ? mergedAdditives : baseFacts.additives,
      cosmeticIngredients: mergedCosmeticIngredients,
      novaGroup: isCosmetic ? null : (mergedAdditives.isNotEmpty ? 4 : 3),
      sources: {
        ...baseFacts.sources,
        'label_ocr': FactSource.label,
      },
    );

    final freshVerdict = isCosmetic
        ? ScoringService.scoreCosmetic(mergedFacts)
        : ScoringService.scoreFood(mergedFacts);

    await UsageService.incrementScanCount(barcode: barcode);
    if (!mounted || opId != _activeOperationId) return;

    state = ScanState(
      status: ScanStatus.scored,
      barcode: barcode,
      facts: mergedFacts,
      verdict: freshVerdict,
      isEnriching: true,
    );

    _logScanHistory(mergedFacts, freshVerdict);

    await _enrichWithAI(
      opId,
      barcode,
      mergedFacts,
      freshVerdict,
      isCosmetic,
      extractedIngredients,
    );
  }

  Future<void> _enrichWithAI(
    int opId,
    String barcode,
    ProductFacts facts,
    ProductVerdict currentVerdict,
    bool isCosmetic,
    String ingredients,
  ) async {
    try {
      final lang = ref.read(languageProvider);
      final profile = ref.read(healthProfileProvider);
      final aiFuture = AIService.analyzeProduct(
        facts.name,
        healthGoal: profile.label,
        isCosmetic: isCosmetic,
        language: lang,
        knownIngredients: ingredients.isNotEmpty ? ingredients : null,
      );
      final imgFuture = (facts.imageUrl == null || facts.imageUrl!.trim().isEmpty)
          ? ProductLookupService.findProductImage(
              facts.name,
              isCosmetic: isCosmetic,
            )
          : Future<String?>.value(facts.imageUrl);
      final results = await Future.wait<dynamic>([aiFuture, imgFuture]);
      final aiResult = results[0] as Map<String, dynamic>?;
      final fetchedImg = results[1] as String?;

      if (!mounted || opId != _activeOperationId) return;

      if (aiResult != null && state.barcode == barcode) {
        final enrichedFacts =
            aiResult['product_facts'] as ProductFacts? ?? facts;
        final enrichedVerdict =
            aiResult['product_verdict'] as ProductVerdict? ?? currentVerdict;

        final mergedAdditives = <AdditiveFact>[...facts.additives];
        for (final a in enrichedFacts.additives) {
          if (!mergedAdditives.any((existing) =>
              (a.code.isNotEmpty && existing.code == a.code) ||
              existing.name.toLowerCase() == a.name.toLowerCase())) {
            mergedAdditives.add(a);
          }
        }

        final mergedNutrition = NutritionPer100(
          kcal: facts.nutrition?.kcal ?? enrichedFacts.nutrition?.kcal,
          sugarG: facts.nutrition?.sugarG ?? enrichedFacts.nutrition?.sugarG,
          satFatG: facts.nutrition?.satFatG ?? enrichedFacts.nutrition?.satFatG,
          saltG: facts.nutrition?.saltG ?? enrichedFacts.nutrition?.saltG,
          fiberG: facts.nutrition?.fiberG ?? enrichedFacts.nutrition?.fiberG,
          proteinG:
              facts.nutrition?.proteinG ?? enrichedFacts.nutrition?.proteinG,
        );

        final mergedFacts = ProductFacts(
          name: facts.name.isNotEmpty ? facts.name : enrichedFacts.name,
          brand: facts.brand.isNotEmpty ? facts.brand : enrichedFacts.brand,
          barcode: facts.barcode.isNotEmpty ? facts.barcode : barcode,
          imageUrl: facts.imageUrl ?? enrichedFacts.imageUrl ?? fetchedImg,
          category: facts.category,
          nutrition: mergedNutrition,
          servingSizeG: facts.servingSizeG ?? enrichedFacts.servingSizeG,
          additives: mergedAdditives,
          cosmeticIngredients: facts.cosmeticIngredients.isNotEmpty
              ? facts.cosmeticIngredients
              : enrichedFacts.cosmeticIngredients,
          novaGroup: facts.novaGroup ?? enrichedFacts.novaGroup,
          isOrganic: facts.isOrganic || enrichedFacts.isOrganic,
          sources: {
            ...facts.sources,
            ...enrichedFacts.sources,
          },
        );

        final updatedVerdict = isCosmetic
            ? ScoringService.scoreCosmetic(mergedFacts)
            : ScoringService.scoreFood(mergedFacts);

        final completeVerdict = ProductVerdict(
          score: updatedVerdict.score,
          verdict: updatedVerdict.verdict,
          negatives: updatedVerdict.negatives.isNotEmpty
              ? updatedVerdict.negatives
              : enrichedVerdict.negatives,
          positives: updatedVerdict.positives.isNotEmpty
              ? updatedVerdict.positives
              : enrichedVerdict.positives,
          overview: enrichedVerdict.overview.isNotEmpty
              ? enrichedVerdict.overview
              : currentVerdict.overview,
          roast: enrichedVerdict.roast ?? currentVerdict.roast,
          alternatives: enrichedVerdict.alternatives.isNotEmpty
              ? enrichedVerdict.alternatives
              : (currentVerdict.alternatives.isNotEmpty
                  ? currentVerdict.alternatives
                  : (isCosmetic
                      ? const <Alternative>[]
                      : VerifiedSwapsDatabase.findSwapsFor(mergedFacts.name)
                          .map((v) => v.toAlternative())
                          .toList())),
          servingSizeText:
              enrichedVerdict.servingSizeText ?? currentVerdict.servingSizeText,
          hasEstimates: facts.nutrition == null ||
              facts.sources.values.any((s) => s == FactSource.aiEstimate),
          isCosmetic: isCosmetic,
          breakdown: updatedVerdict.breakdown ?? enrichedVerdict.breakdown,
          keyTakeaways: enrichedVerdict.keyTakeaways.isNotEmpty
              ? enrichedVerdict.keyTakeaways
              : updatedVerdict.keyTakeaways,
        );

        state = state.copyWith(
          status: ScanStatus.enriched,
          facts: mergedFacts,
          verdict: completeVerdict,
          isEnriching: false,
        );

        _logScanHistory(mergedFacts, completeVerdict);
      } else {
        state = state.copyWith(
          status: ScanStatus.enriched,
          isEnriching: false,
        );
      }
    } on AiLimitReachedException catch (e) {
      debugPrint('ScanController AI rate-limited during enrichment: $e');
      if (mounted && opId == _activeOperationId) {
        // Keep deterministic score already shown; mark enrichment finished cleanly.
        state = state.copyWith(
          status: ScanStatus.enriched,
          isEnriching: false,
        );
      }
    } catch (e) {
      debugPrint('ScanController enrichment error: $e');
      if (mounted && opId == _activeOperationId) {
        state = state.copyWith(
          status: ScanStatus.enriched,
          isEnriching: false,
        );
      }
    }
  }

  /// Manually lookup a product by name (via search sheet)
  Future<void> manualLookup(
    String name, {
    ProductCategory category = ProductCategory.food,
    String? ingredients,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;

    final quotaKey = 'query_${cleanName.toLowerCase().hashCode}';
    final userPlan = ref.read(userPlanProvider);
    if (!UsageService.canScan(userPlan != UserPlan.free, barcode: quotaKey)) {
      _pendingManualLookup = PendingManualLookup(
        name: cleanName,
        category: category,
        ingredients: ingredients,
      );
      _pendingBarcode = null;
      state = const ScanState(status: ScanStatus.outOfScans);
      return;
    }

    _pendingBarcode = null;
    _pendingManualLookup = null;
    final opId = ++_activeOperationId;

    state = const ScanState(status: ScanStatus.lookingUp);

    try {
      final isCosmetic = category == ProductCategory.cosmetic ||
          ProductLookupService.isLikelyCosmetic(cleanName);

      final lang = ref.read(languageProvider);
      final aiResult = await AIService.analyzeProduct(
        cleanName,
        isCosmetic: isCosmetic,
        language: lang,
        knownIngredients: ingredients,
      );

      if (!mounted || opId != _activeOperationId) return;

      if (aiResult == null) {
        state = const ScanState(
          status: ScanStatus.error,
          errorMessage: 'ai_unavailable',
          isOffline: false,
        );
        return;
      }

      await UsageService.incrementScanCount(barcode: quotaKey);
      if (!mounted || opId != _activeOperationId) return;

      final facts = aiResult['product_facts'] as ProductFacts? ??
          ProductFacts(
            name: cleanName,
            brand: '',
            category:
                isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
            sources: {'ai': FactSource.aiEstimate},
          );
      final verdict = aiResult['product_verdict'] as ProductVerdict? ??
          (isCosmetic
              ? ScoringService.scoreCosmetic(facts)
              : ScoringService.scoreFood(facts));

      state = ScanState(
        status: ScanStatus.enriched,
        facts: facts,
        verdict: verdict,
        isEnriching: false,
      );

      _logScanHistory(facts, verdict);
    } on AiLimitReachedException catch (e) {
      if (!mounted || opId != _activeOperationId) return;
      state = ScanState(
        status: ScanStatus.error,
        errorMessage: e.isBurst
            ? 'rate_limit_burst:${e.retryAfterSeconds ?? 30}'
            : 'rate_limit_daily',
      );
    } catch (e) {
      debugPrint('Manual lookup error: $e');
      if (!mounted || opId != _activeOperationId) return;
      state = ScanState(
        status: ScanStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  /// Correct the category (e.g. food -> cosmetic or cosmetic -> food)
  Future<void> changeCategory(ProductCategory newCategory) async {
    final currentFacts = state.facts;
    if (currentFacts == null) return;

    final opId = ++_activeOperationId;
    final isCosmetic = newCategory == ProductCategory.cosmetic;
    final updatedFacts = ProductFacts(
      name: currentFacts.name,
      brand: currentFacts.brand,
      barcode: currentFacts.barcode,
      imageUrl: currentFacts.imageUrl,
      category: newCategory,
      nutrition: isCosmetic ? null : currentFacts.nutrition,
      servingSizeG: isCosmetic ? null : currentFacts.servingSizeG,
      additives: isCosmetic ? const [] : currentFacts.additives,
      cosmeticIngredients: currentFacts.cosmeticIngredients,
      novaGroup: isCosmetic ? null : currentFacts.novaGroup,
      isOrganic: currentFacts.isOrganic,
      sources: currentFacts.sources,
    );

    final updatedVerdict = isCosmetic
        ? ScoringService.scoreCosmetic(updatedFacts)
        : ScoringService.scoreFood(updatedFacts);

    state = state.copyWith(
      facts: updatedFacts,
      verdict: updatedVerdict,
      isEnriching: true,
    );

    if (currentFacts.barcode.isNotEmpty) {
      try {
        if (Hive.isBoxOpen('barcode_db')) {
          final box = Hive.box('barcode_db');
          box.put(
            currentFacts.barcode,
            CachedProduct(
              barcode: currentFacts.barcode,
              name: currentFacts.name,
              timestampMs: DateTime.now().millisecondsSinceEpoch,
            ),
          );
        }
      } catch (_) {}
    }

    _logScanHistory(updatedFacts, updatedVerdict);

    await _enrichWithAI(
      opId,
      currentFacts.barcode,
      updatedFacts,
      updatedVerdict,
      isCosmetic,
      '',
    );
  }

  /// Look up an alternative product WITHOUT incrementing the user's daily scan count.
  Future<void> lookupAlternative(
    String productName, {
    ProductCategory category = ProductCategory.food,
  }) async {
    final cleanName = productName.trim();
    if (cleanName.isEmpty) return;

    final opId = ++_activeOperationId;
    state = const ScanState(status: ScanStatus.lookingUp);

    try {
      final isCosmetic = category == ProductCategory.cosmetic ||
          ProductLookupService.isLikelyCosmetic(cleanName);

      final lang = ref.read(languageProvider);
      final aiResult = await AIService.analyzeProduct(
        cleanName,
        isCosmetic: isCosmetic,
        language: lang,
      );

      if (!mounted || opId != _activeOperationId) return;

      if (aiResult == null) {
        state = const ScanState(
          status: ScanStatus.error,
          errorMessage: 'offline_title',
          isOffline: true,
        );
        return;
      }

      final facts = aiResult['product_facts'] as ProductFacts? ??
          ProductFacts(
            name: cleanName,
            brand: '',
            category:
                isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
            sources: {'ai': FactSource.aiEstimate},
          );
      final verdict = aiResult['product_verdict'] as ProductVerdict? ??
          (isCosmetic
              ? ScoringService.scoreCosmetic(facts)
              : ScoringService.scoreFood(facts));

      state = ScanState(
        status: ScanStatus.enriched,
        facts: facts,
        verdict: verdict,
        isEnriching: false,
      );

      _logScanHistory(facts, verdict);
    } on AiLimitReachedException catch (e) {
      if (!mounted || opId != _activeOperationId) return;
      state = ScanState(
        status: ScanStatus.error,
        errorMessage: e.isBurst
            ? 'rate_limit_burst:${e.retryAfterSeconds ?? 30}'
            : 'rate_limit_daily',
      );
    } catch (e) {
      debugPrint('Alternative lookup error: $e');
      if (!mounted || opId != _activeOperationId) return;
      state = ScanState(
        status: ScanStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  void _logScanHistory(ProductFacts facts, ProductVerdict verdict) {
    try {
      ref.read(storageProvider.notifier).logScan(
            ScanItem(
              productName: facts.name,
              brand: facts.brand,
              barcode: facts.barcode,
              imageUrl: facts.imageUrl ?? '',
              score100: verdict.score,
              verdict: verdict.verdict.name,
              timestamp: DateTime.now(),
              isCosmetic: facts.category == ProductCategory.cosmetic,
              aiResult: {
                'schema': 2,
                'facts': facts.toJson(),
                'verdict': verdict.toJson(),
                'score100': verdict.score,
                'verdict_name': verdict.verdict.name,
                'overview': verdict.overview,
                'roast': verdict.roast,
              },
            ),
          );
    } catch (_) {}
  }
}

final scanControllerProvider =
    StateNotifierProvider<ScanController, ScanState>((ref) {
  return ScanController(ref);
});
