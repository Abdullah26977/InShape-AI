class AppAuthUser {
  const AppAuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.isLocalDemo = false,
  });

  final String uid;
  final String email;
  final String displayName;
  final bool isLocalDemo;

  factory AppAuthUser.fromMap(Map<String, dynamic> map) {
    return AppAuthUser(
      uid: (map['uid'] as String?) ?? 'demo_athlete',
      email: (map['email'] as String?) ?? 'athlete@inshape.ai',
      displayName: (map['displayName'] as String?) ?? 'InShape Athlete',
      isLocalDemo: (map['isLocalDemo'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'isLocalDemo': isLocalDemo,
    };
  }
}
