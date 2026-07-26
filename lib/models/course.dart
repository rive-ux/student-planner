class Course {
  Course({
    required this.id,
    required this.userId,
    required this.name,
    this.createdAt,
  });

  final int id;
  final String userId;
  final String name;
  final DateTime? createdAt;

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'] is int ? json['id'] as int : int.parse(json['id'].toString()),
      userId: json['user_id'] as String,
      name: json['name'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toInsertJson(String userId) {
    return {
      'user_id': userId,
      'name': name.trim(),
    };
  }
}
