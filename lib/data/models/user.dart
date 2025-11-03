class UserModel {
  final int id;
  final String username;
  final String phone;
  final String avatarUrl;
  final String? createdAt;

  UserModel({
    required this.id,
    required this.username,
    required this.phone,
    required this.avatarUrl,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) {
    return UserModel(
      id: int.tryParse('${j['id'] ?? 0}') ?? 0,
      // يدعم username أو name
      username: (j['username'] ?? j['name'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      avatarUrl: (j['avatar_url'] ?? j['avatar'] ?? '').toString(),
      createdAt: j['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'phone': phone,
    'avatar_url': avatarUrl,
    'created_at': createdAt,
  };

  UserModel copyWith({
    int? id,
    String? name,
    String? phone,
    String? avatarUrl,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: name ?? username,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
