class User {
  final String id;
  final String email;
  final String? nickname;
  final String? avatarUrl;

  const User({
    required this.id,
    required this.email,
    this.nickname,
    this.avatarUrl,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      nickname: json['nickname'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nickname': nickname,
      'avatarUrl': avatarUrl,
    };
  }

  String get displayName => nickname ?? email.split('@').first;
}
