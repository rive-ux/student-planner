import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/task.dart';

class TaskService {
  TaskService([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  Future<List<StudentTask>> load() async {
    final userId = _userId;
    if (userId == null) return [];

    final response = await _client
        .from('tasks')
        .select('*, task_attachments(*)')
        .eq('user_id', userId)
        .order('deadline');

    return (response as List)
        .map((row) => _fromRow(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<StudentTask> add(StudentTask task) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _client
        .from('tasks')
        .insert(task.toDbInsert(userId))
        .select()
        .single();

    final saved = StudentTask.fromDb(Map<String, dynamic>.from(response));
    final withAttachments = await _replaceAttachments(saved.id, task.attachments);
    return withAttachments;
  }

  Future<StudentTask> update(StudentTask task) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _client
        .from('tasks')
        .update(task.toDbUpdate())
        .eq('id', task.id)
        .eq('user_id', userId)
        .select()
        .single();

    final saved = StudentTask.fromDb(Map<String, dynamic>.from(response));
    return _replaceAttachments(saved.id, task.attachments);
  }

  Future<void> delete(String taskId) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    await _client
        .from('tasks')
        .delete()
        .eq('id', taskId)
        .eq('user_id', userId);
  }

  StudentTask _fromRow(Map<String, dynamic> json) {
    final task = StudentTask.fromDb(json);
    final rawAttachments = json['task_attachments'];
    if (rawAttachments is! List) return task;

    final attachments = rawAttachments.map((item) {
      final row = Map<String, dynamic>.from(item as Map);
      return TaskAttachment(
        id: row['id'].toString(),
        type: AttachmentType.values.firstWhere(
          (e) => e.name == row['type'],
          orElse: () => AttachmentType.link,
        ),
        name: row['name'] as String? ?? 'file',
        path: row['path'] as String? ?? '',
      );
    }).toList();

    return task.copyWith(attachments: attachments);
  }

  Future<StudentTask> _replaceAttachments(
    String taskId,
    List<TaskAttachment> attachments,
  ) async {
    await _client.from('task_attachments').delete().eq('task_id', taskId);

    if (attachments.isEmpty) {
      final taskRow =
          await _client.from('tasks').select().eq('id', taskId).single();
      return StudentTask.fromDb(Map<String, dynamic>.from(taskRow))
          .copyWith(attachments: const []);
    }

    final rows = attachments
        .map(
          (a) => {
            'task_id': taskId,
            'type': a.type.name,
            'name': a.name,
            'path': a.path,
          },
        )
        .toList();

    final inserted =
        await _client.from('task_attachments').insert(rows).select();

    final savedAttachments = (inserted as List).map((item) {
      final row = Map<String, dynamic>.from(item as Map);
      return TaskAttachment(
        id: row['id'].toString(),
        type: AttachmentType.values.firstWhere(
          (e) => e.name == row['type'],
          orElse: () => AttachmentType.link,
        ),
        name: row['name'] as String? ?? 'file',
        path: row['path'] as String? ?? '',
      );
    }).toList();

    final taskRow = await _client.from('tasks').select().eq('id', taskId).single();
    return StudentTask.fromDb(Map<String, dynamic>.from(taskRow))
        .copyWith(attachments: savedAttachments);
  }
}
