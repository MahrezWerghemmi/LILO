class User {
  const User({
    required this.id,
    required this.displayName,
    this.email,
    this.avatarUrl,
    this.preferredLanguage = 'en',
  });

  final String id;
  final String displayName;
  final String? email;
  final String? avatarUrl;
  final String preferredLanguage;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as String,
        displayName: json['displayName'] as String,
        email: json['email'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        preferredLanguage: json['preferredLanguage'] as String? ?? 'en',
      );
}
