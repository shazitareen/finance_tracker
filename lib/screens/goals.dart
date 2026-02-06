import 'package:flutter/material.dart';
import 'package:finance_tracker05/models/financial_goal.dart';
import 'package:finance_tracker05/services/database_service.dart';
import 'package:finance_tracker05/models/transaction.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FinancialGoalsScreen extends StatefulWidget {
  const FinancialGoalsScreen({super.key});

  @override
  _FinancialGoalsScreenState createState() => _FinancialGoalsScreenState();
}

class _FinancialGoalsScreenState extends State<FinancialGoalsScreen> {
  String? _username;
  DatabaseService? _databaseService;
  List<FinancialGoal> _goals = [];
  String _goalSortOrder = 'Target Amount (Low-High)';

  @override
  void initState() {
    super.initState();
    _initUserAndData();
  }

  Future<void> _initUserAndData() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_user');
    if (username != null) {
      setState(() {
        _username = username;
        _databaseService = DatabaseService(username);
      });
      _loadGoals();
    }
  }

  Future<void> _loadGoals() async {
    final goals = await _databaseService!.getGoals();
    setState(() {
      _goals = goals;
      // Sort _goals accordingly
      if (_goalSortOrder == 'Target Amount (Low-High)') {
        _goals.sort((a, b) => a.target.compareTo(b.target));
      } else if (_goalSortOrder == 'Target Amount (High-Low)') {
        _goals.sort((a, b) => b.target.compareTo(a.target));
      } else if (_goalSortOrder == 'Progress (Low-High)') {
        _goals.sort(
            (a, b) => (a.current / a.target).compareTo(b.current / b.target));
      } else if (_goalSortOrder == 'Progress (High-Low)') {
        _goals.sort(
            (a, b) => (b.current / b.target).compareTo(a.current / a.target));
      }
    });
  }

  void _addMoneyToGoal(FinancialGoal goal) async {
    double? addAmount;
    final maxAdd = (goal.target - goal.current).clamp(0, goal.target);
    if (maxAdd <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Goal already fulfilled!')),
      );
      return;
    }
    await showDialog(
      context: context,
      builder: (context) {
        final addController = TextEditingController();
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Add Money to Goal'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('You can add up to PKR ${maxAdd.toStringAsFixed(0)}'),
                  TextField(
                    controller: addController,
                    decoration: InputDecoration(labelText: 'Amount'),
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) {
                      final entered = double.tryParse(value);
                      if (entered != null && entered > maxAdd) {
                        addController.text = maxAdd.toStringAsFixed(0);
                        addController.selection = TextSelection.fromPosition(
                          TextPosition(offset: addController.text.length),
                        );
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'Amount cannot exceed PKR ${maxAdd.toStringAsFixed(0)}')),
                        );
                      } else if (entered != null && entered <= 0) {
                        addController.clear();
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Enter a positive amount.')),
                        );
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    addAmount = double.tryParse(addController.text);
                    if (addAmount != null &&
                        addAmount! > 0 &&
                        addAmount! <= maxAdd) {
                      // Update goal
                      final updatedGoal = FinancialGoal(
                        id: goal.id,
                        title: goal.title,
                        target: goal.target,
                        current: (goal.current + addAmount!),
                        targetDate: goal.targetDate,
                        description: goal.description,
                      );
                      await _databaseService!.updateGoal(updatedGoal);
                      // Add expense transaction
                      final expense = Transaction(
                        id: _databaseService!.generateId(),
                        title: 'Added to Goal: ${goal.title}',
                        amount: addAmount!,
                        date: DateTime.now(),
                        description: 'Money added to goal',
                        type: 'expense',
                        category: null,
                      );
                      await _databaseService!.addTransaction(expense);
                      _loadGoals();
                      Navigator.pop(context);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                'Enter a valid amount (max PKR ${maxAdd.toStringAsFixed(0)})')),
                      );
                    }
                  },
                  child: Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addGoal() async {
    String? title;
    double? target;
    double? current = 0.0;
    String? description;
    await showDialog(
      context: context,
      builder: (context) {
        final titleController = TextEditingController();
        final targetController = TextEditingController();
        final currentController = TextEditingController(text: '0');
        final descriptionController = TextEditingController();
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Add New Goal'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(labelText: 'Goal Title'),
                    ),
                    TextField(
                      controller: targetController,
                      decoration: InputDecoration(labelText: 'Target Amount'),
                      keyboardType: TextInputType.number,
                      onChanged: (_) {
                        // If current > target, cap current
                        final t = double.tryParse(targetController.text) ?? 0.0;
                        final c =
                            double.tryParse(currentController.text) ?? 0.0;
                        if ((current ?? 0.0) > (target ?? 0.0))
                          current = target ?? 0.0;
                        if ((current ?? 0.0) < 0) current = 0.0;
                        if (c > t) {
                          currentController.text = t.toStringAsFixed(0);
                          currentController.selection =
                              TextSelection.fromPosition(
                            TextPosition(offset: currentController.text.length),
                          );
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    'Progress cannot exceed target amount.')),
                          );
                        }
                      },
                    ),
                    TextField(
                      controller: currentController,
                      decoration: InputDecoration(
                          labelText: 'Progress (Current Amount)'),
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        final t = double.tryParse(targetController.text) ?? 0.0;
                        final c = double.tryParse(value) ?? 0.0;
                        if (c > t) {
                          currentController.text = t.toStringAsFixed(0);
                          currentController.selection =
                              TextSelection.fromPosition(
                            TextPosition(offset: currentController.text.length),
                          );
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    'Progress cannot exceed target amount.')),
                          );
                        } else if (c < 0) {
                          currentController.text = '0';
                          currentController.selection =
                              TextSelection.fromPosition(
                            TextPosition(offset: currentController.text.length),
                          );
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('Progress cannot be negative.')),
                          );
                        }
                      },
                    ),
                    TextField(
                      controller: descriptionController,
                      decoration: InputDecoration(labelText: 'Description'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    title = titleController.text;
                    target = double.tryParse(targetController.text);
                    current = double.tryParse(currentController.text) ?? 0.0;
                    description = descriptionController.text;
                    if (title != null && title!.isNotEmpty && target != null) {
                      if ((current ?? 0.0) > (target ?? 0.0))
                        current = target ?? 0.0;
                      if ((current ?? 0.0) < 0) current = 0.0;
                      final newGoal = FinancialGoal(
                        id: _databaseService!.generateId(),
                        title: title!,
                        target: target!,
                        current: current!,
                        targetDate: DateTime.now(),
                        description: description ?? '',
                      );
                      await _databaseService!.addGoal(newGoal);
                      _loadGoals();
                      Navigator.pop(context);
                    }
                  },
                  child: Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? Color(0xFF121212) : Color(0xFFF5F6FA),
      child: Column(
        children: [
          // Title Card
          Card(
            color: isDark ? Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: EdgeInsets.all(16),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Financial Goals',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Track and manage your savings goals',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Add Goal Button and Sorting Dropdown Card
          Card(
            color: isDark ? Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: EdgeInsets.symmetric(horizontal: 16),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF3B47F5),
                      padding:
                          EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _addGoal,
                    icon: Icon(Icons.add, color: Colors.white),
                    label: Text('Add New Goal',
                        style: TextStyle(color: Colors.white)),
                  ),
                  SizedBox(height: 16),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark ? Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _goalSortOrder,
                        isExpanded: true,
                        dropdownColor:
                            isDark ? Color(0xFF1E1E1E) : Colors.white,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        items: [
                          DropdownMenuItem(
                              value: 'Target Amount (Low-High)',
                              child: Text('Target Amount (Low-High)')),
                          DropdownMenuItem(
                              value: 'Target Amount (High-Low)',
                              child: Text('Target Amount (High-Low)')),
                          DropdownMenuItem(
                              value: 'Progress (Low-High)',
                              child: Text('Progress (Low-High)')),
                          DropdownMenuItem(
                              value: 'Progress (High-Low)',
                              child: Text('Progress (High-Low)')),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _goalSortOrder = val!;
                            // Sort _goals accordingly
                            if (_goalSortOrder == 'Target Amount (Low-High)') {
                              _goals
                                  .sort((a, b) => a.target.compareTo(b.target));
                            } else if (_goalSortOrder ==
                                'Target Amount (High-Low)') {
                              _goals
                                  .sort((a, b) => b.target.compareTo(a.target));
                            } else if (_goalSortOrder ==
                                'Progress (Low-High)') {
                              _goals.sort((a, b) => (a.current / a.target)
                                  .compareTo(b.current / b.target));
                            } else if (_goalSortOrder ==
                                'Progress (High-Low)') {
                              _goals.sort((a, b) => (b.current / b.target)
                                  .compareTo(a.current / a.target));
                            }
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          // Goals List Card (Expanded for vertical layout)
          Expanded(
            child: Card(
              color: isDark ? Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListView.builder(
                padding: EdgeInsets.all(16),
                itemCount: _goals.length,
                itemBuilder: (context, index) {
                  final goal = _goals[index];
                  final progress =
                      goal.target == 0 ? 0.0 : goal.current / goal.target;
                  final isCompleted = goal.current >= goal.target;
                  return Card(
                    margin: EdgeInsets.only(bottom: 16),
                    color: isDark ? Color(0xFF1E1E1E) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  goal.title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isCompleted
                                        ? Colors.grey
                                        : (isDark
                                            ? Colors.white
                                            : Colors.black),
                                    decoration: isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              if (!isCompleted)
                                TextButton(
                                  onPressed: () => _addMoneyToGoal(goal),
                                  child: Text('Add Money'),
                                ),
                              if (isCompleted)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8.0),
                                  child: Icon(Icons.check_circle,
                                      color: Colors.green),
                                ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Current',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'PKR ${goal.current.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Target',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'PKR ${goal.target.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: progress > 1.0 ? 1.0 : progress,
                            backgroundColor: Colors.white,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF3B47F5)),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '${(progress * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF3B47F5),
                            ),
                          ),
                          SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () async {
                                  final edited =
                                      await showDialog<FinancialGoal?>(
                                    context: context,
                                    builder: (context) {
                                      final titleController =
                                          TextEditingController(
                                              text: goal.title);
                                      final targetController =
                                          TextEditingController(
                                              text: goal.target.toString());
                                      final currentController =
                                          TextEditingController(
                                              text: goal.current.toString());
                                      final descriptionController =
                                          TextEditingController(
                                              text: goal.description ?? '');
                                      return StatefulBuilder(
                                        builder: (context, setState) {
                                          return AlertDialog(
                                            title: Text('Edit Goal'),
                                            content: SingleChildScrollView(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  TextField(
                                                    controller: titleController,
                                                    decoration: InputDecoration(
                                                        labelText:
                                                            'Goal Title'),
                                                  ),
                                                  TextField(
                                                    controller:
                                                        targetController,
                                                    decoration: InputDecoration(
                                                        labelText:
                                                            'Target Amount'),
                                                    keyboardType:
                                                        TextInputType.number,
                                                    onChanged: (_) {
                                                      final t = double.tryParse(
                                                              targetController
                                                                  .text) ??
                                                          0.0;
                                                      final c = double.tryParse(
                                                              currentController
                                                                  .text) ??
                                                          0.0;
                                                      if (c > t) {
                                                        currentController.text =
                                                            t.toStringAsFixed(
                                                                0);
                                                        currentController
                                                                .selection =
                                                            TextSelection
                                                                .fromPosition(
                                                          TextPosition(
                                                              offset:
                                                                  currentController
                                                                      .text
                                                                      .length),
                                                        );
                                                        setState(() {});
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                              content: Text(
                                                                  'Progress cannot exceed target amount.')),
                                                        );
                                                      }
                                                    },
                                                  ),
                                                  TextField(
                                                    controller:
                                                        currentController,
                                                    decoration: InputDecoration(
                                                        labelText:
                                                            'Progress (Current Amount)'),
                                                    keyboardType:
                                                        TextInputType.number,
                                                    onChanged: (value) {
                                                      final t = double.tryParse(
                                                              targetController
                                                                  .text) ??
                                                          0.0;
                                                      final c = double.tryParse(
                                                              value) ??
                                                          0.0;
                                                      if (c > t) {
                                                        currentController.text =
                                                            t.toStringAsFixed(
                                                                0);
                                                        currentController
                                                                .selection =
                                                            TextSelection
                                                                .fromPosition(
                                                          TextPosition(
                                                              offset:
                                                                  currentController
                                                                      .text
                                                                      .length),
                                                        );
                                                        setState(() {});
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                              content: Text(
                                                                  'Progress cannot exceed target amount.')),
                                                        );
                                                      } else if (c < 0) {
                                                        currentController.text =
                                                            '0';
                                                        currentController
                                                                .selection =
                                                            TextSelection
                                                                .fromPosition(
                                                          TextPosition(
                                                              offset:
                                                                  currentController
                                                                      .text
                                                                      .length),
                                                        );
                                                        setState(() {});
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                              content: Text(
                                                                  'Progress cannot be negative.')),
                                                        );
                                                      }
                                                    },
                                                  ),
                                                  TextField(
                                                    controller:
                                                        descriptionController,
                                                    decoration: InputDecoration(
                                                        labelText:
                                                            'Description'),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(context),
                                                child: Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                onPressed: () {
                                                  final newTarget =
                                                      double.tryParse(
                                                              targetController
                                                                  .text) ??
                                                          goal.target;
                                                  double newCurrent =
                                                      double.tryParse(
                                                              currentController
                                                                  .text) ??
                                                          goal.current;
                                                  if (newCurrent > newTarget)
                                                    newCurrent = newTarget;
                                                  if (newCurrent < 0)
                                                    newCurrent = 0.0;
                                                  final editedGoal =
                                                      FinancialGoal(
                                                    id: goal.id,
                                                    title: titleController.text,
                                                    target: newTarget,
                                                    current: newCurrent,
                                                    targetDate: goal.targetDate,
                                                    description:
                                                        descriptionController
                                                            .text,
                                                  );
                                                  Navigator.pop(
                                                      context, editedGoal);
                                                },
                                                child: Text('Save'),
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  );
                                  if (edited != null) {
                                    await _databaseService!.updateGoal(edited);
                                    _loadGoals();
                                  }
                                },
                                icon: Icon(Icons.edit, size: 18),
                                label: Text('Edit'),
                                style: TextButton.styleFrom(
                                  foregroundColor: isDark
                                      ? Colors.white70
                                      : Colors.grey[700],
                                ),
                              ),
                              SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () async {
                                  await _databaseService!.deleteGoal(goal.id);
                                  _loadGoals();
                                },
                                icon: Icon(Icons.delete, size: 18),
                                label: Text('Delete'),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red[400],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
