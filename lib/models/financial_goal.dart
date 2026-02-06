import 'package:hive/hive.dart';
import 'package:finance_tracker05/models/user_profile.dart';

part 'financial_goal.g.dart';

@HiveType(typeId: 1)
class FinancialGoal extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final double target;

  @HiveField(3)
  double current;

  @HiveField(4)
  final DateTime targetDate;

  @HiveField(5)
  final String? description;

  FinancialGoal({
    required this.id,
    required this.title,
    required this.target,
    required this.current,
    required this.targetDate,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'target': target,
      'current': current,
      'targetDate': targetDate.toIso8601String(),
      'description': description,
    };
  }

  factory FinancialGoal.fromJson(Map<String, dynamic> json) {
    return FinancialGoal(
      id: json['id'],
      title: json['title'],
      target: json['target'].toDouble(),
      current: json['current'].toDouble(),
      targetDate: DateTime.parse(json['targetDate']),
      description: json['description'],
    );
  }

  FinancialGoal copyWith({
    String? id,
    String? title,
    double? target,
    double? current,
    DateTime? targetDate,
    String? description,
  }) {
    return FinancialGoal(
      id: id ?? this.id,
      title: title ?? this.title,
      target: target ?? this.target,
      current: current ?? this.current,
      targetDate: targetDate ?? this.targetDate,
      description: description ?? this.description,
    );
  }

  String getFormattedTarget() {
    return '₨${target.toStringAsFixed(0)}';
  }

  String getFormattedCurrent() {
    return '₨${current.toStringAsFixed(0)}';
  }

  double get progress => current / target;
  double get remaining => target - current;
  bool get isCompleted => current >= target;
}
