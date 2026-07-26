class GradeEntry {
  GradeEntry({
    required this.id,
    required this.courseName,
    required this.assignmentType,
    required this.grade,
  });

  final String id;
  final String courseName;
  final String assignmentType;
  final int grade;

  static const assignmentTypes = [
    'Reading',
    'Project',
    'Exam',
    'Quiz',
    'Other',
  ];
  static const gradeValues = [5, 6, 7, 8, 9, 10];

  bool get isDraft => id.startsWith('local_');

  bool get isComplete =>
      courseName.trim().isNotEmpty &&
      assignmentTypes.contains(assignmentType) &&
      gradeValues.contains(grade);

  GradeEntry copyWith({
    String? id,
    String? courseName,
    String? assignmentType,
    int? grade,
  }) {
    return GradeEntry(
      id: id ?? this.id,
      courseName: courseName ?? this.courseName,
      assignmentType: assignmentType ?? this.assignmentType,
      grade: grade ?? this.grade,
    );
  }

  factory GradeEntry.fromJson(Map<String, dynamic> json) {
    return GradeEntry(
      id: json['id'] as String,
      courseName: (json['course_name'] ?? json['courseName'] ?? '') as String,
      assignmentType:
          (json['assignment_type'] ?? json['assignmentType'] ?? 'Exam')
              as String,
      grade: json['grade'] is int
          ? json['grade'] as int
          : int.tryParse(json['grade'].toString()) ?? 5,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course_name': courseName,
      'assignment_type': assignmentType,
      'grade': grade,
    };
  }
}
