import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/task_controller.dart';
import '../widgets/app_page_layout.dart';

class CompletedTasksScreen extends StatelessWidget {
  const CompletedTasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppPageLayout(
      title: 'Completed Tasks',
      onBack: () => Navigator.of(context).pop(),
      body: Consumer<TaskController>(
        builder: (context, taskController, _) {
          final completedTasks = taskController.completedTasks;

          if (completedTasks.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No completed tasks yet.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: completedTasks.length,
            itemBuilder: (context, index) {
              final task = completedTasks[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: Colors.green,
                child: ListTile(
                  leading: const Icon(
                    Icons.check_circle,
                    color: Colors.white,
                  ),
                  title: Text(
                    task.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    [
                      task.course,
                      if (task.taskType?.isNotEmpty == true) task.taskType!,
                    ].join(' • '),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  trailing: Text(
                    _formatDate(task.deadline),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
