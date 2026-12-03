/// A node-fed farm pool's standing and regen, as the count ring's details
/// popup shows it.
class RegenDetails {
  const RegenDetails({
    required this.count,
    required this.cap,
    required this.perMinute,
    required this.period,
    required this.progress,
  });

  /// How many stand now.
  final int count;

  /// How many stand before regen stops (NodeService.capOfType).
  final int cap;

  /// The zone's regen for the pool, per minute.
  final double perMinute;

  /// How long one takes to grow back; null with nothing feeding the pool.
  final Duration? period;

  /// How far the next one is through growing back, 0..1; null at the cap.
  final double? progress;
}
