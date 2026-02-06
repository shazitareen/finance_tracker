import 'package:flutter/material.dart';
import 'package:finance_tracker05/models/transaction.dart';
import 'package:finance_tracker05/services/database_service.dart';
import 'package:intl/intl.dart';
import 'package:finance_tracker05/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finance_tracker05/models/category.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  _ExpensesScreenState createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _sortOrder = 'Date (Newest)';
  String _categoryFilter = 'All Categories';
  String? _username;
  DatabaseService? _databaseService;
  List<Transaction> _expenses = [];
  List<Category> _categories = [];
  DateTime _expensesMonth = DateTime.now();
  UserProfile? _userProfile;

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
      await _databaseService!.init();
      _loadExpenses();
      setState(() {
        _categories = _databaseService!.getAllCategories();
      });
      await _loadUserProfile();
    }
  }

  void _loadExpenses() {
    if (_databaseService == null) return;
    setState(() {
      _expenses = _databaseService!
          .getTransactionsByType('expense')
          .where((t) =>
              t.date.year == _expensesMonth.year &&
              t.date.month == _expensesMonth.month)
          .toList();
    });
  }

  Future<void> _loadUserProfile() async {
    if (_databaseService == null) return;
    final profile = _databaseService!.getUserProfile();
    if (profile != null) {
      setState(() {
        _userProfile = profile;
      });
    }
  }

  List<Transaction> get _filteredExpenses {
    List<Transaction> filtered = _expenses.where((expense) {
      final query = _searchController.text.toLowerCase();
      final matchesText = expense.title.toLowerCase().contains(query) ||
          expense.description.toLowerCase().contains(query);
      final matchesCategory = _categoryFilter == 'All Categories'
          ? true
          : (expense.category ?? 'Other') == _categoryFilter;
      return matchesText && matchesCategory;
    }).toList();
    if (_sortOrder == 'Date (Newest)' || _sortOrder == 'Date...') {
      filtered.sort((a, b) => b.date.compareTo(a.date));
    } else if (_sortOrder == 'Date (Oldest)') {
      filtered.sort((a, b) => a.date.compareTo(b.date));
    } else if (_sortOrder == 'Cost (Low)') {
      filtered.sort((a, b) => a.amount.compareTo(b.amount));
    } else if (_sortOrder == 'Cost (High)') {
      filtered.sort((a, b) => b.amount.compareTo(a.amount));
    }
    return filtered;
  }

  double get _currentMonthTotal =>
      _expenses.fold(0.0, (sum, e) => sum + e.amount);
  Map<String, double> get _currentMonthByCategory {
    final map = <String, double>{};
    for (final e in _expenses) {
      final key = e.category ?? 'Other';
      map[key] = (map[key] ?? 0) + e.amount;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? Color(0xFF121212) : Color(0xFFF5F6FA),
      child: SingleChildScrollView(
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
                      'Expenses',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Log and manage your expenses',
                      style: TextStyle(
                        fontSize: 16,
                        color: isDark ? Colors.white70 : Colors.grey[700],
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('This Month Total:',
                            style: TextStyle(
                                color: isDark
                                    ? Colors.white70
                                    : Colors.grey[700])),
                        Text('₨${_currentMonthTotal.toStringAsFixed(0)}',
                            style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Month Navigation and Add Button Card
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
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.chevron_left,
                              color: isDark ? Colors.white : Color(0xFF3B47F5)),
                          onPressed: () {
                            setState(() {
                              _expensesMonth = DateTime(_expensesMonth.year,
                                  _expensesMonth.month - 1, 1);
                              _loadExpenses();
                            });
                          },
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              DateFormat('MMMM yyyy').format(_expensesMonth),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color:
                                    isDark ? Colors.white : Color(0xFF3B47F5),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.chevron_right,
                              color: isDark ? Colors.white : Color(0xFF3B47F5)),
                          onPressed: () {
                            setState(() {
                              _expensesMonth = DateTime(_expensesMonth.year,
                                  _expensesMonth.month + 1, 1);
                              _loadExpenses();
                            });
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF3B47F5),
                        padding:
                            EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () async {
                        String? title;
                        double? amount;
                        DateTime? date = DateTime.now();
                        String? description;
                        String? selectedCategory;
                        await showDialog(
                          context: context,
                          builder: (context) {
                            final titleController = TextEditingController();
                            final amountController = TextEditingController();
                            final descriptionController =
                                TextEditingController();
                            String? tempCategory = selectedCategory;
                            return AlertDialog(
                              title: Text('Add New Expense'),
                              content: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextField(
                                      controller: titleController,
                                      decoration:
                                          InputDecoration(labelText: 'Title'),
                                    ),
                                    TextField(
                                      controller: amountController,
                                      decoration:
                                          InputDecoration(labelText: 'Amount'),
                                      keyboardType:
                                          TextInputType.numberWithOptions(
                                              decimal: true),
                                    ),
                                    TextField(
                                      controller: descriptionController,
                                      decoration: InputDecoration(
                                          labelText: 'Description'),
                                    ),
                                    SizedBox(height: 8),
                                    DropdownButtonFormField<String>(
                                      decoration: InputDecoration(
                                          labelText: 'Category'),
                                      initialValue: tempCategory,
                                      items: [
                                        ..._categories.map((c) =>
                                            DropdownMenuItem(
                                                value: c.name,
                                                child: Text(c.name))),
                                        DropdownMenuItem(
                                            value: 'Other',
                                            child: Text('Other')),
                                      ],
                                      onChanged: (v) => tempCategory = v,
                                    ),
                                    SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Text('Date: '),
                                        TextButton(
                                          child: Text(DateFormat('yyyy-MM-dd')
                                              .format(date!)),
                                          onPressed: () async {
                                            final picked = await showDatePicker(
                                              context: context,
                                              initialDate: date!,
                                              firstDate: DateTime(2000),
                                              lastDate: DateTime(2100),
                                            );
                                            if (picked != null) {
                                              date = picked;
                                            }
                                          },
                                        ),
                                      ],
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
                                    amount =
                                        double.tryParse(amountController.text);
                                    description = descriptionController.text;
                                    selectedCategory = tempCategory;
                                    if (title != null &&
                                        title!.isNotEmpty &&
                                        amount != null) {
                                      final transaction = Transaction(
                                        id: _databaseService!.generateId(),
                                        title: title!,
                                        amount: amount!,
                                        date: date!,
                                        description: description ?? '',
                                        type: 'expense',
                                        category: selectedCategory,
                                      );
                                      await _databaseService!
                                          .addTransaction(transaction);
                                      _loadExpenses();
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
                      icon: Icon(Icons.add, color: Colors.white),
                      label: Text('Add New Expense',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12),
            // Search and Filter Card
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
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black),
                      decoration: InputDecoration(
                        hintText: 'Search expenses...',
                        hintStyle: TextStyle(
                            color: isDark ? Colors.white70 : Colors.grey[600]),
                        prefixIcon: Icon(Icons.search,
                            color: isDark ? Colors.white70 : Colors.grey[600]),
                        filled: true,
                        fillColor: isDark ? Color(0xFF1E1E1E) : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isDark ? Color(0xFF1E1E1E) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _sortOrder,
                                isExpanded: true,
                                dropdownColor:
                                    isDark ? Color(0xFF1E1E1E) : Colors.white,
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'Date (Newest)',
                                    child: Text('Date (Newest)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Date (Oldest)',
                                    child: Text('Date (Oldest)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Cost (Low)',
                                    child: Text('Cost (Low)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Cost (High)',
                                    child: Text('Cost (High)'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null)
                                    setState(() => _sortOrder = value);
                                },
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isDark ? Color(0xFF1E1E1E) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _categoryFilter,
                                isExpanded: true,
                                dropdownColor:
                                    isDark ? Color(0xFF1E1E1E) : Colors.white,
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                                items: [
                                  DropdownMenuItem(
                                      value: 'All Categories',
                                      child: Text('All Categories')),
                                  ..._categories.map((c) => DropdownMenuItem(
                                      value: c.name, child: Text(c.name))),
                                  DropdownMenuItem(
                                      value: 'Other', child: Text('Other')),
                                ],
                                onChanged: (value) {
                                  if (value != null)
                                    setState(() => _categoryFilter = value);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12),
            // Expenses List Card (no Expanded)
            Card(
              color: isDark ? Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                padding: EdgeInsets.all(16),
                itemCount: _filteredExpenses.length,
                itemBuilder: (context, index) {
                  final expense = _filteredExpenses[index];
                  return Card(
                    margin: EdgeInsets.only(bottom: 8),
                    color: isDark ? Color(0xFF1E1E1E) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  expense.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  DateFormat('MMM d, yyyy')
                                      .format(expense.date),
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Category: ${expense.category ?? 'Other'}',
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                if (expense.description.isNotEmpty) ...[
                                  SizedBox(height: 2),
                                  Text(
                                    expense.description,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            '₨${expense.amount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.red[400],
                            ),
                          ),
                          SizedBox(width: 8),
                          Column(
                            children: [
                              TextButton.icon(
                                onPressed: () async {
                                  final edited = await showDialog<Transaction?>(
                                    context: context,
                                    builder: (context) {
                                      final titleController =
                                          TextEditingController(
                                              text: expense.title);
                                      final amountController =
                                          TextEditingController(
                                              text: expense.amount.toString());
                                      final descriptionController =
                                          TextEditingController(
                                              text: expense.description);
                                      DateTime date = expense.date;
                                      String? tempCategory =
                                          expense.category ?? 'Other';
                                      return AlertDialog(
                                        title: Text('Edit Expense'),
                                        content: SingleChildScrollView(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              TextField(
                                                controller: titleController,
                                                decoration: InputDecoration(
                                                    labelText: 'Title'),
                                              ),
                                              TextField(
                                                controller: amountController,
                                                decoration: InputDecoration(
                                                    labelText: 'Amount'),
                                                keyboardType: TextInputType
                                                    .numberWithOptions(
                                                        decimal: true),
                                              ),
                                              TextField(
                                                controller:
                                                    descriptionController,
                                                decoration: InputDecoration(
                                                    labelText: 'Description'),
                                              ),
                                              SizedBox(height: 8),
                                              DropdownButtonFormField<String>(
                                                decoration: InputDecoration(
                                                    labelText: 'Category'),
                                                initialValue: tempCategory,
                                                items: [
                                                  ..._categories.map((c) =>
                                                      DropdownMenuItem(
                                                          value: c.name,
                                                          child: Text(c.name))),
                                                  DropdownMenuItem(
                                                      value: 'Other',
                                                      child: Text('Other')),
                                                ],
                                                onChanged: (v) =>
                                                    tempCategory = v,
                                              ),
                                              SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  Text('Date: '),
                                                  TextButton(
                                                    child: Text(
                                                        DateFormat('yyyy-MM-dd')
                                                            .format(date)),
                                                    onPressed: () async {
                                                      final picked =
                                                          await showDatePicker(
                                                        context: context,
                                                        initialDate: date,
                                                        firstDate:
                                                            DateTime(2000),
                                                        lastDate:
                                                            DateTime(2100),
                                                      );
                                                      if (picked != null) {
                                                        date = picked;
                                                      }
                                                    },
                                                  ),
                                                ],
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
                                              final editedTransaction =
                                                  Transaction(
                                                id: expense.id,
                                                title: titleController.text,
                                                amount: double.tryParse(
                                                        amountController
                                                            .text) ??
                                                    expense.amount,
                                                date: date,
                                                description:
                                                    descriptionController.text,
                                                type: 'expense',
                                                category: tempCategory,
                                              );
                                              Navigator.pop(
                                                  context, editedTransaction);
                                            },
                                            child: Text('Save'),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                  if (edited != null) {
                                    await _databaseService!
                                        .updateTransaction(edited);
                                    _loadExpenses();
                                  }
                                },
                                icon: Icon(Icons.edit, size: 16),
                                label: Text('Edit',
                                    style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(
                                  foregroundColor: isDark
                                      ? Colors.white70
                                      : Colors.grey[700],
                                  minimumSize: Size(0, 32),
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  await _databaseService!
                                      .deleteTransaction(expense.id);
                                  _loadExpenses();
                                },
                                icon: Icon(Icons.delete, size: 16),
                                label: Text('Delete',
                                    style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red[400],
                                  minimumSize: Size(0, 32),
                                  padding: EdgeInsets.symmetric(horizontal: 4),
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
            // Monthly breakdown by category
            Card(
              color: isDark ? Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('This Month by Category',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black)),
                    SizedBox(height: 8),
                    ..._currentMonthByCategory.entries.map((e) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(e.key,
                                  style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.grey[700])),
                              Text('₨${e.value.toStringAsFixed(0)}',
                                  style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
