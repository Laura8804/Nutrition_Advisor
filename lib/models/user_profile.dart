class UserProfile {
  final String uid;
  final String email;
  final int age;
  final double weightKg;
  final double heightM;
  final String gender;
  final List<String> healthConditions;

  const UserProfile({
    required this.uid,
    required this.email,
    required this.age,
    required this.weightKg,
    required this.heightM,
    required this.gender,
    required this.healthConditions,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'age': age,
      'weightKg': weightKg,
      'heightM': heightM,
      'gender': gender,
      'healthConditions': healthConditions,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: map['uid'] as String,
      email: map['email'] as String,
      age: (map['age'] as num).toInt(),
      weightKg: (map['weightKg'] as num).toDouble(),
      heightM: (map['heightM'] as num).toDouble(),
      gender: map['gender'] as String,
      healthConditions: List<String>.from(map['healthConditions'] ?? const []),
    );
  }
}
