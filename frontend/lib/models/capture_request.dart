/// Payload for POST /api/my-pokemons
class CaptureRequest {
  final String nameOrId;
  final String nickname;
  final int level;
  final String notes;

  const CaptureRequest({
    required this.nameOrId,
    required this.nickname,
    required this.level,
    required this.notes,
  });

  Map<String, dynamic> toJson() => {
        'nameOrId': nameOrId,
        'nickname': nickname,
        'level': level,
        'notes': notes,
      };
}
