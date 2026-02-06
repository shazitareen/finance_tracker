import 'package:hive/hive.dart';
import 'package:finance_tracker05/models/user_profile.dart';

part 'transaction.g.dart';

@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final String description;

  @HiveField(5)
  final String type; // 'income' or 'expense'

  @HiveField(6)
  final String? category;

  @HiveField(7)
  final bool isRecurring;

  @HiveField(8)
  final String? recurringFrequency;

  @HiveField(9)
  final String? receiptPath;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    this.description = '',
    required this.type,
    this.category,
    this.isRecurring = false,
    this.recurringFrequency,
    this.receiptPath,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'description': description,
      'type': type,
      'category': category,
      'isRecurring': isRecurring,
      'recurringFrequency': recurringFrequency,
      'receiptPath': receiptPath,
    };
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      title: json['title'],
      amount: json['amount'].toDouble(),
      date: DateTime.parse(json['date']),
      description: json['description'] ?? '',
      type: json['type'],
      category: json['category'],
      isRecurring: json['isRecurring'] ?? false,
      recurringFrequency: json['recurringFrequency'],
      receiptPath: json['receiptPath'],
    );
  }

  Transaction copyWith({
    String? id,
    String? title,
    double? amount,
    DateTime? date,
    String? description,
    String? type,
    String? category,
    bool? isRecurring,
    String? recurringFrequency,
    String? receiptPath,
  }) {
    return Transaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      description: description ?? this.description,
      type: type ?? this.type,
      category: category ?? this.category,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringFrequency: recurringFrequency ?? this.recurringFrequency,
      receiptPath: receiptPath ?? this.receiptPath,
    );
  }

  // Format amount with currency symbol
  String getFormattedAmount() {
    return '₨${amount.toStringAsFixed(2)}';
  }
}
