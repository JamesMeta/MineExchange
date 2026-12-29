import 'package:economycraft/classes/modals/company.dart';

class Player {
  final int id;
  final String name;
  final String deliveryAddress;
  final String avatarUrl;
  final bool ai;
  double money;
  final DateTime createdAt;
  final bool automaticOrderFulfillment;

  /// Colony this player is a member of (not necessarily its owner).
  final int? linkedColonyId;

  /// The joined colony row for [linkedColonyId], when the query embedded it.
  final Company? linkedColony;

  /// Row id in `ai_type` (the citizen's job) for AI players, otherwise null.
  final int? aiTypeId;

  Player({
    required this.id,
    required this.name,
    required this.deliveryAddress,
    required this.avatarUrl,
    required this.ai,
    required this.money,
    required this.createdAt,
    required this.automaticOrderFulfillment,
    this.linkedColonyId,
    this.linkedColony,
    this.aiTypeId,
  });

  /// Cash minus [debt], what they still owe on loans. Loans are paid out in
  /// cash, so without subtracting them, borrowing would raise net worth.
  double netWorthWithDebt(double debt) => money - debt;

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      id:
          map['id'] is int
              ? map['id'] as int
              : int.tryParse(map['id'].toString()) ?? 0,
      name: map['minecraft_username']?.toString() ?? '',
      deliveryAddress:
          map['delivery_address']?.toString() ??
          map['deliveryAddress']?.toString() ??
          '',
      avatarUrl:
          map['avatar_url']?.toString() ?? map['avatarUrl']?.toString() ?? '',
      ai:
          map['ai'] is bool
              ? map['ai'] as bool
              : (map['ai']?.toString().toLowerCase() == 'true'),
      money:
          map['money'] is num
              ? (map['money'] as num).toDouble()
              : double.tryParse(map['money'].toString()) ?? 0.0,
      createdAt: DateTime.parse(
        map['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      automaticOrderFulfillment:
          map['automatic_order_fulfillment'] is bool
              ? map['automatic_order_fulfillment'] as bool
              : (map['automatic_order_fulfillment']?.toString().toLowerCase() ==
                  'true'),
      linkedColonyId:
          map['linked_colony'] is int
              ? map['linked_colony'] as int
              : int.tryParse(map['linked_colony']?.toString() ?? ''),
      linkedColony:
          map['linked_colony_details'] is Map<String, dynamic>
              ? Company.fromMap(
                map['linked_colony_details'] as Map<String, dynamic>,
              )
              : null,
      aiTypeId:
          map['ai_type'] is int
              ? map['ai_type'] as int
              : int.tryParse(map['ai_type']?.toString() ?? ''),
    );
  }
}
