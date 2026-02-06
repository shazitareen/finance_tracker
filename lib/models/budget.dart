import 'package:hive/hive.dart';

part 'budget.g.dart';

@HiveType(typeId: 2)
class Budget extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final double amount;

  @HiveField(2)
  final DateTime month;

  Budget({
    required this.id,
    required this.amount,
    required this.month,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'month': month.toIso8601String(),
    };
  }

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id'],
      amount: json['amount'].toDouble(),
      month: DateTime.parse(json['month']),
    );
  }

  Budget copyWith({
    String? id,
    double? amount,
    DateTime? month,
  }) {
    return Budget(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      month: month ?? this.month,
    );
  }

  String getFormattedAmount() {
    return '₨${amount.toStringAsFixed(2)}';
  }
}
