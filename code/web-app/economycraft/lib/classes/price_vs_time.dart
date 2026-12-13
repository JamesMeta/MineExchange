class PriceVsTime {
  final DateTime time;
  final double price;

  PriceVsTime({required this.time, required this.price});

  /// Reduces noise in a time-sorted series by averaging the points that fall
  /// into each [bucket]-sized window, starting from the first point.
  ///
  /// Each averaged point is stamped with the time of the latest point in its
  /// window, so the line still ends at the most recent data.
  static List<PriceVsTime> downsample(
    List<PriceVsTime> sortedData,
    Duration bucket,
  ) {
    if (sortedData.length < 2 || bucket <= Duration.zero) return sortedData;

    final start = sortedData.first.time;
    final averaged = <PriceVsTime>[];

    var currentBucket = 0;
    var sum = 0.0;
    var count = 0;
    var latestTime = start;

    for (final point in sortedData) {
      final bucketIndex =
          point.time.difference(start).inMilliseconds ~/ bucket.inMilliseconds;

      if (bucketIndex != currentBucket && count > 0) {
        averaged.add(PriceVsTime(time: latestTime, price: sum / count));
        sum = 0;
        count = 0;
      }

      currentBucket = bucketIndex;
      sum += point.price;
      count++;
      latestTime = point.time;
    }
    averaged.add(PriceVsTime(time: latestTime, price: sum / count));

    return averaged;
  }

  @override
  String toString() {
    return 'PriceVsTime(time: $time, price: $price)';
  }
}
