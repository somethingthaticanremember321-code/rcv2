import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

final shoppingListProvider = StateNotifierProvider<ShoppingListNotifier, List<String>>((ref) {
  return ShoppingListNotifier();
});

class ShoppingListNotifier extends StateNotifier<List<String>> {
  ShoppingListNotifier() : super([]) {
    _load();
  }

  void _load() {
    final box = Hive.box('settings');
    final dynamic items = box.get('shoppingList', defaultValue: <String>[]);
    if (items is List) {
      state = items.cast<String>();
    } else {
      state = [];
    }
  }

  void toggleItem(String itemName) {
    if (state.contains(itemName)) {
      state = state.where((e) => e != itemName).toList();
    } else {
      state = [...state, itemName];
    }
    Hive.box('settings').put('shoppingList', state);
  }
  
  void removeItem(String itemName) {
    state = state.where((e) => e != itemName).toList();
    Hive.box('settings').put('shoppingList', state);
  }
}
