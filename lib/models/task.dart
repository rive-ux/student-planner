enum TaskStatus { pending, completed, overdue }

enum TaskPriority { high, medium, low }

enum AttachmentType { pdf, image, link }

class TaskAttachment {
  TaskAttachment({
    required this.id,
    required this.type,
    required this.name,
    required this.path,
  });

  final String id;
  final AttachmentType type;
  final String name;
  final String path; // Path lokal ose URL për link
}

class StudentTask {
  StudentTask({
    required this.id,
    required this.title,
    required this.course,
    required this.deadline,
    required this.status,
    this.description,
    this.priority = TaskPriority.medium,
    this.attachments = const [],
    this.taskType, // Tipi i task-it: Reading, Project, Exam, Quiz, Other
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String title;
  final String course;
  final DateTime deadline;
  final TaskStatus status;
  final String? description;
  final TaskPriority priority;
  final List<TaskAttachment> attachments;
  final String? taskType; // Tipi i task-it
  final DateTime createdAt;

  bool get isOverdue {
    final endOfDeadlineDay = DateTime(
      deadline.year,
      deadline.month,
      deadline.day,
      23,
      59,
      59,
    );
    return status == TaskStatus.pending &&
        endOfDeadlineDay.isBefore(DateTime.now());
  }

  /// Calendar-only date (no time / timezone shift).
  static DateTime calendarDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Parse a stored deadline without losing the selected calendar day.
  static DateTime parseDeadline(dynamic raw) {
    final parsed = DateTime.parse(raw.toString());
    // Legacy rows: local midnight was saved via toUtc() (e.g. 21:00Z / 22:00Z).
    if (parsed.isUtc && (parsed.hour != 0 || parsed.minute != 0)) {
      final local = parsed.toLocal();
      return DateTime(local.year, local.month, local.day);
    }
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// Store deadline as UTC midnight of the selected calendar day.
  static String deadlineToDb(DateTime deadline) {
    final date = calendarDate(deadline);
    return DateTime.utc(date.year, date.month, date.day).toIso8601String();
  }

  StudentTask copyWith({
    String? id,
    String? title,
    String? course,
    DateTime? deadline,
    TaskStatus? status,
    String? description,
    TaskPriority? priority,
    List<TaskAttachment>? attachments,
    String? taskType,
    DateTime? createdAt,
  }) {
    return StudentTask(
      id: id ?? this.id,
      title: title ?? this.title,
      course: course ?? this.course,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      attachments: attachments ?? this.attachments,
      taskType: taskType ?? this.taskType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Konverton në Map për ruajtje
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'course': course,
      'deadline': deadlineToDb(deadline),
      'status': status.name,
      'description': description,
      'priority': priority.name,
      'taskType': taskType, // Shto tipin e task-it
      'attachments': attachments.map((a) => {
        'id': a.id,
        'type': a.type.name,
        'name': a.name,
        'path': a.path,
      }).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  // Krijon nga Map
  factory StudentTask.fromJson(Map<String, dynamic> json) {
    return StudentTask(
      id: json['id'] as String,
      title: json['title'] as String,
      course: json['course'] as String,
      deadline: parseDeadline(json['deadline']),
      status: TaskStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TaskStatus.pending,
      ),
      description: json['description'] as String?,
      priority: TaskPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      taskType: json['taskType'] as String?, // Lexo tipin e task-it
      attachments: (json['attachments'] as List<dynamic>?)
          ?.map((a) => TaskAttachment(
                id: a['id'] as String,
                type: AttachmentType.values.firstWhere(
                  (e) => e.name == a['type'],
                  orElse: () => AttachmentType.link,
                ),
                name: a['name'] as String,
                path: a['path'] as String,
              ))
          .toList() ?? [],
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  factory StudentTask.fromDb(Map<String, dynamic> json) {
    return StudentTask(
      id: json['id'].toString(),
      title: json['title'] as String,
      course: (json['course_name'] ?? json['course'] ?? '') as String,
      deadline: parseDeadline(json['deadline']),
      status: TaskStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TaskStatus.pending,
      ),
      description: json['description'] as String?,
      priority: TaskPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      taskType: json['task_type'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toDbInsert(String userId, {int? courseId}) {
    return {
      'user_id': userId,
      if (courseId != null) 'course_id': courseId,
      'title': title,
      'course_name': course,
      'description': description,
      'deadline': deadlineToDb(deadline),
      'status': status.name,
      'priority': priority.name,
      'task_type': taskType,
    };
  }

  Map<String, dynamic> toDbUpdate({int? courseId}) {
    return {
      if (courseId != null) 'course_id': courseId,
      'title': title,
      'course_name': course,
      'description': description,
      'deadline': deadlineToDb(deadline),
      'status': status.name,
      'priority': priority.name,
      'task_type': taskType,
    };
  }
}