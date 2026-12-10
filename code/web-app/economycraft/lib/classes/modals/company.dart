class Company {
  final int id;
  String name;
  String avatarUrl;
  final int reputation;
  final double evaluation;
  bool isPublic;
  final int userId;
  final DateTime createdAt;
  final bool verified;
  double? visibilityFactor;
  final double taxRate;
  final double taxIncomeDaily;
  final int population;

  Company({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.reputation,
    required this.evaluation,
    required this.isPublic,
    required this.userId,
    required this.createdAt,
    required this.verified,
    this.visibilityFactor,
    required this.taxRate,
    required this.taxIncomeDaily,
    required this.population,
  });

  factory Company.fromMap(Map<String, dynamic> map) {
    return Company(
      id:
          map['id'] is int
              ? map['id'] as int
              : int.tryParse(map['id'].toString()) ?? 0,
      name: map['name']?.toString() ?? '',
      avatarUrl:
          map['avatar_url']?.toString() ?? map['avatarUrl']?.toString() ?? '',
      reputation:
          map['reputation'] is int
              ? map['reputation'] as int
              : int.tryParse(map['reputation'].toString()) ?? 0,
      evaluation:
          map['evaluation'] is num
              ? (map['evaluation'] as num).toDouble()
              : double.tryParse(map['evaluation'].toString()) ?? 0.0,
      isPublic:
          map['is_public'] is bool
              ? map['is_public'] as bool
              : (map['is_public']?.toString().toLowerCase() == 'true'),
      userId:
          map['user_id'] is int
              ? map['user_id'] as int
              : int.tryParse(map['user_id'].toString()) ?? 0,
      createdAt: DateTime.parse(
        map['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      verified:
          map['verified'] is bool
              ? map['verified'] as bool
              : (map['verified']?.toString().toLowerCase() == 'true'),
      visibilityFactor:
          map['visibility_factor'] == null
              ? null
              : (map['visibility_factor'] is num
                  ? (map['visibility_factor'] as num).toDouble()
                  : double.tryParse(map['visibility_factor'].toString())),
      taxRate:
          map['tax_rate'] is num
              ? (map['tax_rate'] as num).toDouble()
              : double.tryParse(map['tax_rate'].toString()) ?? 0.0,
      taxIncomeDaily:
          map['tax_income_daily'] is num
              ? (map['tax_income_daily'] as num).toDouble()
              : double.tryParse(map['tax_income_daily'].toString()) ?? 0.0,
      population:
          map['population'] is int
              ? map['population'] as int
              : int.tryParse(map['population'].toString()) ?? 0,
    );
  }
}
