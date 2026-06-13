class User {
  final String id;
  final String username;
  final String? token;
  final DateTime? lastLogin;

  User({required this.id, required this.username, this.token, this.lastLogin});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['userId'] ?? json['id'] ?? '',
      username: json['username'] ?? '',
      token: json['token'],
      lastLogin:
          json['lastLogin'] != null ? DateTime.parse(json['lastLogin']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'token': token,
      'lastLogin': lastLogin?.toIso8601String(),
    };
  }
}
