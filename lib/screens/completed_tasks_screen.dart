import 'package:flutter/material.dart';

import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glow_card.dart';

class CompletedTasksScreen extends StatelessWidget {
  const CompletedTasksScreen({
    super.key,
    required this.tasks,
  });

  final List<Map<String, dynamic>> tasks;

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      appBar: const PremiumAppBar(
        title: 'Completed tasks',
        subtitle: 'A record of everything you have finished',
      ),
      body: SafeArea(
        top: false,
        child: tasks.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.task_alt_rounded,
                    title: 'No completed tasks yet',
                    message: 'Tasks you finish will appear here.',
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                itemCount: tasks.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: SectionHeading(
                        title: 'Task history',
                        subtitle:
                            '${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'} completed',
                      ),
                    );
                  }
                  return _completedTaskTile(tasks[index - 1]);
                },
              ),
      ),
    );
  }

  Widget _completedTaskTile(Map<String, dynamic> task) {
    final title = (task['task_title'] ?? 'Completed task').toString();
    final source =
        task['source_type'] == 'daily_task' ? 'Daily task' : 'Offerwall';
    final reward = num.tryParse('${task['reward_coins'] ?? 0}') ?? 0;
    final completedAt = DateTime.tryParse('${task['completed_at'] ?? ''}');
    final date = completedAt == null
        ? ''
        : '${completedAt.toLocal().day.toString().padLeft(2, '0')}/'
            '${completedAt.toLocal().month.toString().padLeft(2, '0')}/'
            '${completedAt.toLocal().year}';
    final rewardLabel =
        '+${reward.toStringAsFixed(reward % 1 == 0 ? 0 : 2)} coins';

    return GlowCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      radius: radiusLarge,
      gradient: cyanBlueGradient,
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.task_alt_rounded,
            color: mint,
            size: 44,
            radius: 14,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [source, date].where((value) => value.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: .88),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            rewardLabel,
            style: bodySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
