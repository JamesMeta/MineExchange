/// What an item usually sells for: the average of its recent sales, before
/// tax.
class UsualPrice {
  /// How far back sales count.
  static const int days = 30;

  /// With fewer sales, one odd price would decide the average.
  static const int _minSales = 3;

  final double average;
  final int saleCount;

  const UsualPrice({required this.average, required this.saleCount});

  factory UsualPrice.fromMap(Map<String, dynamic> map) {
    return UsualPrice(
      average: (map['average_price'] as num).toDouble(),
      saleCount: map['sale_count'] as int,
    );
  }

  /// How far [price], before tax, is from the average, in whole percent. -12
  /// is 12% below. Null if there are too few sales to compare with.
  int? percentDifference(double price) {
    if (saleCount < _minSales || average <= 0) return null;
    return ((price / average - 1) * 100).round();
  }
}
