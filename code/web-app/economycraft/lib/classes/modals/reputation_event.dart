/// Why a colony's reputation changed, matching `reputation_history.category`.
enum ReputationCategory {
  loan,
  pricing,
  order,
  admin,

  /// A category value the app doesn't know yet.
  other;

  static ReputationCategory fromName(String? name) {
    return ReputationCategory.values.firstWhere(
      (category) => category.name == name,
      orElse: () => ReputationCategory.other,
    );
  }
}

/// A row of `reputation_history`: one change to a colony's reputation and
/// what caused it.
class ReputationEvent {
  final int id;
  final DateTime createdAt;
  final int companyId;
  final int delta;
  final int reputationAfter;
  final ReputationCategory category;
  final String description;

  /// The citizen responsible, or null for colony-wide events.
  final int? userId;

  /// The listing involved, for pricing events.
  final int? productId;

  ReputationEvent({
    required this.id,
    required this.createdAt,
    required this.companyId,
    required this.delta,
    required this.reputationAfter,
    required this.category,
    required this.description,
    this.userId,
    this.productId,
  });

  bool get isPositive => delta > 0;

  factory ReputationEvent.fromMap(Map<String, dynamic> map) {
    return ReputationEvent(
      id: _toInt(map['id']) ?? 0,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      companyId: _toInt(map['company_id']) ?? 0,
      delta: _toInt(map['delta']) ?? 0,
      reputationAfter: _toInt(map['reputation_after']) ?? 0,
      category: ReputationCategory.fromName(map['category']?.toString()),
      description: map['description']?.toString() ?? '',
      userId: _toInt(map['user_id']),
      productId: _toInt(map['product_id']),
    );
  }

  static int? _toInt(Object? value) {
    return value is int ? value : int.tryParse(value?.toString() ?? '');
  }
}
