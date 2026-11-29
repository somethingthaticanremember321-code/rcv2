import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/scan_item.dart';
import '../providers/user_provider.dart';

class StorageService extends StateNotifier<List<ScanItem>> {
  final Ref ref;
  static const String _boxName = 'scan_history';

  StorageService(this.ref) : super([]) {
    _loadFromHive();
  }

  void _loadFromHive() {
    final box = Hive.box(_boxName);
    final items = <ScanItem>[];
    for (int i = 0; i < box.length; i++) {
      final raw = box.getAt(i);
      if (raw != null) {
        items.add(ScanItem.fromJson(Map<dynamic, dynamic>.from(raw)));
      }
    }
    state = items;
  }

  bool get canLogScan {
    final currentPlan = ref.read(userPlanProvider);
    return !(currentPlan == UserPlan.free && state.length >= 50);
  }

  bool logScan(ScanItem item) {
    if (!canLogScan) return false;

    // Deduplicate scans of the same product within 5 minutes (e.g. background AI enrichment)
    final existingIdx = state.indexWhere((existing) =>
        existing.barcode.isNotEmpty &&
        existing.barcode == item.barcode &&
        item.timestamp.difference(existing.timestamp).inMinutes.abs() < 5);

    if (existingIdx != -1) {
      final updated = List<ScanItem>.from(state);
      updated[existingIdx] = item;
      state = updated;
    } else {
      state = [item, ...state];
    }
    _saveToHive();
    return true;
  }

  void toggleFavorite(int index) {
    if (index < 0 || index >= state.length) return;
    final updated = List<ScanItem>.from(state);
    updated[index].isFavorite = !updated[index].isFavorite;
    state = updated;
    _saveToHive();
  }

  void removeScan(int index) {
    if (index < 0 || index >= state.length) return;
    final updated = List<ScanItem>.from(state);
    updated.removeAt(index);
    state = updated;
    _saveToHive();
  }

  List<ScanItem> get favorites => state.where((e) => e.isFavorite).toList();

  double getAverageHealthScore() {
    if (state.isEmpty) return 0.0;
    final total = state.fold(0.0, (sum, item) => sum + item.healthScore);
    return total / state.length;
  }

  void clearAll() {
    state = [];
    _saveToHive();
  }

  double get bestScore {
    if (state.isEmpty) return 0.0;
    return state.map((e) => e.healthScore).reduce((a, b) => a > b ? a : b);
  }

  double get worstScore {
    if (state.isEmpty) return 0.0;
    return state.map((e) => e.healthScore).reduce((a, b) => a < b ? a : b);
  }

  int get totalScans => state.length;

  void _saveToHive() {
    final box = Hive.box(_boxName);
    box.clear();
    for (final item in state) {
      box.add(item.toJson());
    }
  }
}

final storageProvider =
    StateNotifierProvider<StorageService, List<ScanItem>>((ref) {
  return StorageService(ref);
});
