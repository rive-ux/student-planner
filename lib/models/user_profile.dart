class UserProfile {
  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.fieldOfStudy,
    this.profilePhoto,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String name;
  final String email;
  final String? fieldOfStudy;
  final String? profilePhoto;
  final DateTime createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? json['name'] as String
          : (json['email'] as String? ?? 'Student').split('@').first,
      email: json['email'] as String? ?? '',
      fieldOfStudy: json['field_of_study'] as String?,
      profilePhoto: json['profile_photo'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'name': name.trim(),
      'field_of_study': fieldOfStudy?.trim(),
      'profile_photo': profilePhoto,
    };
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? fieldOfStudy,
    String? profilePhoto,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      fieldOfStudy: fieldOfStudy ?? this.fieldOfStudy,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
