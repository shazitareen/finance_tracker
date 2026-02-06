import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'package:finance_tracker05/models/transaction.dart';
import 'package:finance_tracker05/models/financial_goal.dart';
import 'package:finance_tracker05/models/user_profile.dart';
import 'package:finance_tracker05/models/budget.dart';
import 'package:finance_tracker05/models/category.dart';

class DatabaseService {
  final String username;
  final _uuid = Uuid();

  DatabaseService(this.username);

  String get _transactionsBox => 'transactions_$username';
  String get _goalsBox => 'goals_$username';
  String get _settingsBox => 'settings_$username';
  String get _profileBox => 'profile_$username';
  String get _budgetBox => 'budget_$username';
  String get _categoryBox => 'categories_$username';

  // Initialize boxes
  Future<void> init() async {
    await Hive.openBox<Transaction>(_transactionsBox);
    await Hive.openBox<FinancialGoal>(_goalsBox);
    await Hive.openBox(_settingsBox);
    await Hive.openBox<UserProfile>(_profileBox);
    await Hive.openBox<Budget>(_budgetBox);
    await Hive.openBox<Category>(_categoryBox);
  }

  // Transaction methods
  Future<void> addTransaction(Transaction transaction) async {
    final box = Hive.box<Transaction>(_transactionsBox);
    await box.put(transaction.id, transaction);
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final box = Hive.box<Transaction>(_transactionsBox);
    await box.put(transaction.id, transaction);
  }

  Future<void> deleteTransaction(String id) async {
    final box = Hive.box<Transaction>(_transactionsBox);
    await box.delete(id);
  }

  List<Transaction> getAllTransactions() {
    final box = Hive.box<Transaction>(_transactionsBox);
    return box.values.toList();
  }

  List<Transaction> getTransactionsByType(String type) {
    final box = Hive.box<Transaction>(_transactionsBox);
    return box.values.where((t) => t.type == type).toList();
  }

  List<Transaction> getTransactionsByDateRange(DateTime start, DateTime end) {
    final box = Hive.box<Transaction>(_transactionsBox);
    return box.values
        .where((t) => t.date.isAfter(start) && t.date.isBefore(end))
        .toList();
  }

  double getTotalIncome() {
    final box = Hive.box<Transaction>(_transactionsBox);
    return box.values
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double getTotalExpenses() {
    final box = Hive.box<Transaction>(_transactionsBox);
    return box.values
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Financial Goal methods
  Future<void> addGoal(FinancialGoal goal) async {
    final box = await Hive.openBox<FinancialGoal>(_goalsBox);
    await box.put(goal.id, goal);
  }

  Future<void> updateGoal(FinancialGoal goal) async {
    final box = await Hive.openBox<FinancialGoal>(_goalsBox);
    await box.put(goal.id, goal);
  }

  Future<void> deleteGoal(String id) async {
    final box = await Hive.openBox<FinancialGoal>(_goalsBox);
    await box.delete(id);
  }

  Future<List<FinancialGoal>> getGoals() async {
    final box = await Hive.openBox<FinancialGoal>(_goalsBox);
    return box.values.toList();
  }

  // Settings methods
  Future<void> saveSetting(String key, dynamic value) async {
    final box = Hive.box(_settingsBox);
    await box.put(key, value);
  }

  dynamic getSetting(String key) {
    final box = Hive.box(_settingsBox);
    return box.get(key);
  }

  // User Profile methods
  Future<void> saveUserProfile(UserProfile profile) async {
    final box = Hive.box<UserProfile>(_profileBox);
    await box.put('current_user', profile);
  }

  UserProfile? getUserProfile() {
    final box = Hive.box<UserProfile>(_profileBox);
    return box.get('current_user');
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    final box = Hive.box<UserProfile>(_profileBox);
    await box.put('current_user', profile);
  }

  // Budget methods
  Future<void> addBudget(Budget budget) async {
    final box = Hive.box<Budget>(_budgetBox);
    await box.put(budget.id, budget);
  }

  Future<void> updateBudget(Budget budget) async {
    final box = Hive.box<Budget>(_budgetBox);
    await box.put(budget.id, budget);
  }

  Future<void> deleteBudget(String id) async {
    final box = Hive.box<Budget>(_budgetBox);
    await box.delete(id);
  }

  List<Budget> getAllBudgets() {
    final box = Hive.box<Budget>(_budgetBox);
    return box.values.toList();
  }

  Budget? getBudgetForMonth(DateTime month) {
    final box = Hive.box<Budget>(_budgetBox);
    return box.values.firstWhere(
      (b) => b.month.year == month.year && b.month.month == month.month,
      orElse: () => Budget(
        id: _uuid.v4(),
        amount: 0,
        month: month,
      ),
    );
  }

  // Category methods
  Future<void> addCategory(Category category) async {
    final box = Hive.box<Category>(_categoryBox);
    await box.put(category.id, category);
  }

  Future<void> updateCategory(Category category) async {
    final box = Hive.box<Category>(_categoryBox);
    await box.put(category.id, category);
  }

  Future<void> deleteCategory(String id) async {
    final box = Hive.box<Category>(_categoryBox);
    await box.delete(id);
  }

  List<Category> getAllCategories() {
    final box = Hive.box<Category>(_categoryBox);
    return box.values.toList();
  }

  // Helper methods
  String generateId() => _uuid.v4();

  // Export all user data to a serializable map
  Future<Map<String, dynamic>> exportAllData() async {
    final transactions = Hive.box<Transaction>(_transactionsBox).values
        .map((t) => t.toJson())
        .toList();
    final goals = Hive.box<FinancialGoal>(_goalsBox).values
        .map((g) => g.toJson())
        .toList();
    final settingsBox = Hive.box(_settingsBox);
    final settings = <String, dynamic>{};
    for (final key in settingsBox.keys) {
      settings[key.toString()] = settingsBox.get(key);
    }
    final profile = Hive.box<UserProfile>(_profileBox).get('current_user')?.toJson();
    final budgets = Hive.box<Budget>(_budgetBox).values
        .map((b) => b.toJson())
        .toList();
    final categories = Hive.box<Category>(_categoryBox).values
        .map((c) => c.toJson())
        .toList();

    return {
      'username': username,
      'profile': profile,
      'transactions': transactions,
      'financialGoals': goals,
      'budgets': budgets,
      'categories': categories,
      'settings': settings,
      'exportedAt': DateTime.now().toIso8601String(),
      'schemaVersion': 1,
    };
  }

  // Import all data from a map. Overwrites existing content for this user.
  Future<void> importAllData(Map<String, dynamic> data) async {
    await init();

    // Clear existing
    await Hive.box<Transaction>(_transactionsBox).clear();
    await Hive.box<FinancialGoal>(_goalsBox).clear();
    await Hive.box(_settingsBox).clear();
    await Hive.box<UserProfile>(_profileBox).clear();
    await Hive.box<Budget>(_budgetBox).clear();
    await Hive.box<Category>(_categoryBox).clear();

    // Profile
    final profileJson = data['profile'];
    if (profileJson != null) {
      final profile = UserProfile.fromJson(Map<String, dynamic>.from(profileJson));
      await Hive.box<UserProfile>(_profileBox).put('current_user', profile);
    }

    // Transactions
    final txList = (data['transactions'] as List<dynamic>? ?? <dynamic>[])
        .map((e) => Transaction.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final txBox = Hive.box<Transaction>(_transactionsBox);
    for (final tx in txList) {
      await txBox.put(tx.id, tx);
    }

    // Goals
    final goalList = (data['financialGoals'] as List<dynamic>? ?? <dynamic>[])
        .map((e) => FinancialGoal.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final goalBox = Hive.box<FinancialGoal>(_goalsBox);
    for (final g in goalList) {
      await goalBox.put(g.id, g);
    }

    // Budgets
    final budgetList = (data['budgets'] as List<dynamic>? ?? <dynamic>[])
        .map((e) => Budget.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final budgetBox = Hive.box<Budget>(_budgetBox);
    for (final b in budgetList) {
      await budgetBox.put(b.id, b);
    }

    // Categories
    final categoryList = (data['categories'] as List<dynamic>? ?? <dynamic>[])
        .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final categoryBox = Hive.box<Category>(_categoryBox);
    for (final c in categoryList) {
      await categoryBox.put(c.id, c);
    }

    // Settings
    final settingsMap = Map<String, dynamic>.from(data['settings'] ?? {});
    final settingsBox = Hive.box(_settingsBox);
    for (final entry in settingsMap.entries) {
      await settingsBox.put(entry.key, entry.value);
    }
  }
} 