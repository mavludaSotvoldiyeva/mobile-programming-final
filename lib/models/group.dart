import 'dart:math';

/// Generates a random 6-character uppercase invite code avoiding ambiguous
/// characters (0, O, 1, I).
String generateInviteCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random.secure();
  return List.generate(
    6,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
}

/// Data models for Apartment Groups and Group Activity Logs.
/// Owned by Member 1 (Komil Qodirov).
class Group {
  final String id;
  final String name;
  final String flatNumber;
  final String description;
  final int monthlyBudgetUzs;
  final int memberCount;
  final int totalSpentUzs;
  final bool isArchived;
  final DateTime createdAt;
  final String ownerId;
  final String inviteCode;

  const Group({
    required this.id,
    required this.name,
    required this.flatNumber,
    this.description = '',
    required this.monthlyBudgetUzs,
    this.memberCount = 1,
    this.totalSpentUzs = 0,
    this.isArchived = false,
    required this.createdAt,
    this.ownerId = '',
    this.inviteCode = '',
  });

  /// Creates an updated copy of this [Group] while keeping unchanged fields.
  Group copyWith({
    String? id,
    String? name,
    String? flatNumber,
    String? description,
    int? monthlyBudgetUzs,
    int? memberCount,
    int? totalSpentUzs,
    bool? isArchived,
    DateTime? createdAt,
    String? ownerId,
    String? inviteCode,
  }) {
    return Group(
      id: id ?? this.id,
      name: name ?? this.name,
      flatNumber: flatNumber ?? this.flatNumber,
      description: description ?? this.description,
      monthlyBudgetUzs: monthlyBudgetUzs ?? this.monthlyBudgetUzs,
      memberCount: memberCount ?? this.memberCount,
      totalSpentUzs: totalSpentUzs ?? this.totalSpentUzs,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      ownerId: ownerId ?? this.ownerId,
      inviteCode: inviteCode ?? this.inviteCode,
    );
  }

  /// Converts this [Group] instance into a JSON-compatible map for SharedPreferences.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'flatNumber': flatNumber,
      'description': description,
      'monthlyBudgetUzs': monthlyBudgetUzs,
      'memberCount': memberCount,
      'totalSpentUzs': totalSpentUzs,
      'isArchived': isArchived,
      'createdAt': createdAt.toIso8601String(),
      'ownerId': ownerId,
      'inviteCode': inviteCode,
    };
  }

  /// Reconstructs a [Group] instance from a decoded JSON map.
  factory Group.fromJson(Map<String, dynamic> json) {
    return Group(
      id: json['id'] as String,
      name: json['name'] as String,
      flatNumber: (json['flatNumber'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      monthlyBudgetUzs: (json['monthlyBudgetUzs'] as num?)?.toInt() ?? 0,
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 1,
      totalSpentUzs: (json['totalSpentUzs'] as num?)?.toInt() ?? 0,
      isArchived: (json['isArchived'] as bool?) ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      ownerId: (json['ownerId'] as String?) ?? '',
      inviteCode: (json['inviteCode'] as String?) ?? '',
    );
  }
}

/// Represents a single chronological action inside an apartment group
/// (e.g., group created, expense added, roommate joined, repayment recorded).
class ActivityLogItem {
  final String id;
  final String groupId;
  final String message;
  final String type;
  final DateTime timestamp;

  const ActivityLogItem({
    required this.id,
    required this.groupId,
    required this.message,
    this.type = 'group',
    required this.timestamp,
  });

  /// Converts this [ActivityLogItem] into a JSON-compatible map for SharedPreferences.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'message': message,
      'type': type,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Reconstructs an [ActivityLogItem] from a decoded JSON map.
  factory ActivityLogItem.fromJson(Map<String, dynamic> json) {
    return ActivityLogItem(
      id: json['id'] as String,
      groupId: json['groupId'] as String,
      message: json['message'] as String,
      type: (json['type'] as String?) ?? 'group',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }
}
