
/// Represents a roommate living in a shared apartment group.
/// Owned by Member 4 (Dilnavoz Sultonova).
class Roommate {
  final String id;
  final String groupId;
  final String name;
  final String telegramUsername;
  final String roomNote;
  final String phoneNote;

  const Roommate({
    required this.id,
    required this.groupId,
    required this.name,
    this.telegramUsername = '',
    this.roomNote = '',
    this.phoneNote = '',
  });

  /// Creates an updated copy of this [Roommate]
  /// while keeping unchanged fields.
  Roommate copyWith({
    String? id,
    String? groupId,
    String? name,
    String? telegramUsername,
    String? roomNote,
    String? phoneNote,
  }) {
    return Roommate(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      telegramUsername: telegramUsername ?? this.telegramUsername,
      roomNote: roomNote ?? this.roomNote,
      phoneNote: phoneNote ?? this.phoneNote,
    );
  }

  /// Converts this [Roommate] into a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'name': name,
      'telegramUsername': telegramUsername,
      'roomNote': roomNote,
      'phoneNote': phoneNote,
    };
  }

  /// Reconstructs a [Roommate] from a decoded JSON map.
  factory Roommate.fromJson(Map<String, dynamic> json) {
    return Roommate(
      id: json['id'] as String,
      groupId: json['groupId'] as String,
      name: json['name'] as String,
      telegramUsername:
          (json['telegramUsername'] as String?) ?? '',
      roomNote: (json['roomNote'] as String?) ?? '',
      phoneNote: (json['phoneNote'] as String?) ?? '',
    );
  }
}
