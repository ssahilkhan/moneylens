import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/goal.dart';
import '../../providers/goal_provider.dart';
import '../../widgets/glass_card.dart';

class AddGoalScreen extends StatefulWidget {
  final Goal? goal;
  const AddGoalScreen({super.key, this.goal});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  late final TextEditingController _currentController;
  DateTime? _deadline;
  TimeOfDay? _deadlineTime;
  late String _selectedEmoji;

  final List<String> _emojis = ['🎯', '💻', '🚗', '✈️', '🏠', '💰', '📚', '🏥', '💍', '🎓'];

  bool get _isEditing => widget.goal != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.goal?.title ?? '');
    _targetController = TextEditingController(
      text: widget.goal != null ? widget.goal!.targetAmount.toStringAsFixed(0) : '',
    );
    _currentController = TextEditingController(
      text: widget.goal != null ? widget.goal!.currentAmount.toStringAsFixed(0) : '',
    );
    _selectedEmoji = widget.goal?.emoji ?? '🎯';
    _deadline = widget.goal?.deadline;
    if (widget.goal?.deadlineTime != null) {
      final parts = widget.goal!.deadlineTime!.split(':');
      _deadlineTime = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 0,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _currentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final target = double.tryParse(_targetController.text.trim());
    if (title.isEmpty || target == null || target <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a title and target amount')),
      );
      return;
    }

    if (_deadline != null && _deadline!.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deadline must be in the future')),
      );
      return;
    }

    String? deadlineTimeStr;
    if (_deadlineTime != null && _deadline != null) {
      deadlineTimeStr = '${_deadlineTime!.hour.toString().padLeft(2, '0')}:${_deadlineTime!.minute.toString().padLeft(2, '0')}';
    }

    final goal = Goal(
      id: widget.goal?.id,
      userId: widget.goal?.userId ?? '',
      title: title,
      emoji: _selectedEmoji,
      targetAmount: target,
      currentAmount: double.tryParse(_currentController.text.trim()) ?? 0,
      deadline: _deadline,
      deadlineTime: deadlineTimeStr,
      timezone: 'UTC',
    );

    try {
      if (_isEditing) {
        await context.read<GoalProvider>().updateGoal(goal);
      } else {
        await context.read<GoalProvider>().addGoal(goal);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _dismissKeyboard() {
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Goal' : 'New Goal')),
      body: GestureDetector(
        onTap: _dismissKeyboard,
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What do you want to save for?',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Choose an icon', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _emojis.map((e) {
                final isSelected = _selectedEmoji == e;
                return GestureDetector(
                  onTap: () => setState(() => _selectedEmoji = e),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.electricBlue.withOpacity(0.2) : AppTheme.cardLight,
                      borderRadius: BorderRadius.circular(14),
                      border: isSelected ? Border.all(color: AppTheme.electricBlue) : null,
                    ),
                    child: Center(child: Text(e, style: const TextStyle(fontSize: 22))),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            GlassCard(
              child: Column(
                children: [
                  TextField(
                    controller: _titleController,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Goal Title',
                      hintText: 'e.g. New Laptop, Bike, Trip to Goa',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _targetController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Target Amount (₹)',
                      prefixText: '₹ ',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _currentController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Already Saved (₹)',
                      prefixText: '₹ ',
                      hintText: '0',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _deadline ?? DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            datePickerTheme: DatePickerThemeData(
                              backgroundColor: AppTheme.cardDark,
                              surfaceTintColor: Colors.transparent,
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setState(() => _deadline = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppTheme.cardLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Deadline Date', style: TextStyle(color: AppTheme.textSecondary)),
                          Text(
                            _deadline != null
                                ? '${_deadline!.day}/${_deadline!.month}/${_deadline!.year}'
                                : 'Set a deadline date',
                            style: TextStyle(
                              color: _deadline != null ? AppTheme.electricBlue : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _deadlineTime ?? TimeOfDay.now(),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            timePickerTheme: TimePickerThemeData(
                              backgroundColor: AppTheme.cardDark,
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setState(() => _deadlineTime = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppTheme.cardLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Deadline Time', style: TextStyle(color: AppTheme.textSecondary)),
                          Text(
                            _deadlineTime != null
                                ? '${_deadlineTime!.hour.toString().padLeft(2, '0')}:${_deadlineTime!.minute.toString().padLeft(2, '0')}'
                                : 'Set a deadline time (optional)',
                            style: TextStyle(
                              color: _deadlineTime != null ? AppTheme.electricBlue : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _submit,
                child: Text(_isEditing ? 'Update Goal' : 'Create Goal'),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}