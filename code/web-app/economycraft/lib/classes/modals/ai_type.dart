/// A row of the `ai_type` table: a job an AI citizen can hold, matching a
/// MineColonies job.
class AiType {
  final int id;
  final int? code;
  final String name;

  AiType({required this.id, required this.code, required this.name});

  factory AiType.fromMap(Map<String, dynamic> map) {
    return AiType(
      id:
          map['id'] is int
              ? map['id'] as int
              : int.tryParse(map['id'].toString()) ?? 0,
      code:
          map['ai_type'] is int
              ? map['ai_type'] as int
              : int.tryParse(map['ai_type']?.toString() ?? ''),
      name: map['ai_type_name']?.toString() ?? '',
    );
  }
}
