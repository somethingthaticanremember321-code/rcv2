import 'package:hive/hive.dart';

part 'cached_product.g.dart';

@HiveType(typeId: 0)
class CachedProduct extends HiveObject {
  @HiveField(0)
  final String barcode;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int timestampMs;

  CachedProduct({
    required this.barcode,
    required this.name,
    required this.timestampMs,
  });

  bool get isExpired {
    final now = DateTime.now().millisecondsSinceEpoch;
    final ageMs = now - timestampMs;
    // 30 days TTL
    final thirtyDaysMs = 30 * 24 * 60 * 60 * 1000;
    return ageMs > thirtyDaysMs;
  }
}
