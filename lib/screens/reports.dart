import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:finance_tracker05/models/transaction.dart';
import 'package:finance_tracker05/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finance_tracker05/models/category.dart';

// Helper function for calendar
bool isSameDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return false;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  _ReportsScreenState createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String? _username;
  DatabaseService? _databaseService;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();
  String _sortOrder = 'Newest';
  String _typeFilter = 'All';
  String _categoryFilter = 'All Categories';
  final String _selectedFilter =
      'Current Month (${DateFormat('MMMM yyyy').format(DateTime.now())})';
  List<Transaction> _allTransactions = [];
  List<Transaction> _filteredTransactions = [];
  final List<String> _sortOptions = ['Newest', 'Oldest'];
  final List<String> _typeOptions = ['All', 'Income', 'Expense'];
  List<Category> _categories = [];

  // Add missing state for summary and chart
  Map<DateTime, double> _expensesByDay = {};
  Map<String, double> _categorySpending = {};
  double _totalForSelectedDay = 0.0;
  double _totalForWeek = 0.0;
  double _totalForMonth = 0.0;
  double _totalForYear = 0.0;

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
      _loadTransactions();
      setState(() {
        _categories = _databaseService!.getAllCategories();
      });
    }
  }

  void _loadTransactions() {
    if (_databaseService == null) return;
    setState(() {
      _allTransactions = _databaseService!.getAllTransactions();
      _filterTransactions();
      _calculateSummaryData();
    });
  }

  void _filterTransactions() {
    final startOfMonth = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final endOfMonth =
        DateTime(_focusedDay.year, _focusedDay.month + 1, 0, 23, 59, 59);
    List<Transaction> filtered = _allTransactions
        .where((t) =>
            t.date.isAfter(startOfMonth.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(endOfMonth.add(const Duration(seconds: 1))))
        .toList();
    if (_typeFilter == 'Income') {
      filtered = filtered.where((t) => t.type == 'income').toList();
    } else if (_typeFilter == 'Expense') {
      filtered = filtered.where((t) => t.type == 'expense').toList();
    }
    if (_categoryFilter != 'All Categories') {
      filtered = filtered
          .where((t) => (t.category ?? 'Other') == _categoryFilter)
          .toList();
    }
    if (_sortOrder == 'Newest') {
      filtered.sort((a, b) => b.date.compareTo(a.date));
    } else {
      filtered.sort((a, b) => a.date.compareTo(b.date));
    }
    _filteredTransactions = filtered;
  }

  void _calculateSummaryData() {
    _expensesByDay = {};
    _categorySpending = {};
    _totalForSelectedDay = 0.0;
    _totalForWeek = 0.0;
    _totalForMonth = 0.0;
    _totalForYear = 0.0;

    final now = DateTime.now();
    final startOfWeek = _selectedDay != null
        ? _selectedDay!.subtract(Duration(days: _selectedDay!.weekday - 1))
        : now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(Duration(days: 6));
    final startOfMonth = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final endOfMonth =
        DateTime(_focusedDay.year, _focusedDay.month + 1, 0, 23, 59, 59);
    final startOfYear = DateTime(_focusedDay.year, 1, 1);
    final endOfYear = DateTime(_focusedDay.year, 12, 31, 23, 59, 59);
    for (final t in _allTransactions) {
      if (t.type == 'expense') {
        final day = DateTime(t.date.year, t.date.month, t.date.day);
        _expensesByDay[day] = (_expensesByDay[day] ?? 0) + t.amount;
        _categorySpending[t.category ?? 'Other'] =
            (_categorySpending[t.category ?? 'Other'] ?? 0) + t.amount;
        if (_selectedDay != null && isSameDay(t.date, _selectedDay)) {
          _totalForSelectedDay += t.amount;
        }
        if (t.date.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(endOfWeek.add(const Duration(seconds: 1)))) {
          _totalForWeek += t.amount;
        }
        if (t.date.isAfter(startOfMonth.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(endOfMonth.add(const Duration(seconds: 1)))) {
          _totalForMonth += t.amount;
        }
        if (t.date.isAfter(startOfYear.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(endOfYear.add(const Duration(seconds: 1)))) {
          _totalForYear += t.amount;
        }
      }
    }
  }

  void _onMonthChanged(DateTime newMonth) {
    setState(() {
      _focusedDay = newMonth;
      _filterTransactions();
      _calculateSummaryData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    _filterTransactions();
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
                      'Reports & Insights',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Visualize your spending patterns',
                      style: TextStyle(
                        fontSize: 16,
                        color: isDark ? Colors.white70 : Colors.grey[700],
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Current Month Expenses:',
                            style: TextStyle(
                                color: isDark
                                    ? Colors.white70
                                    : Colors.grey[700])),
                        Text('PKR ${_totalForMonth.toStringAsFixed(0)}',
                            style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Recent Transactions Card
            Card(
              color: isDark ? Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: EdgeInsets.symmetric(horizontal: 16),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Transactions',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        DropdownButton<String>(
                          value: _typeFilter,
                          items: _typeOptions
                              .map((type) => DropdownMenuItem(
                                    value: type,
                                    child: Text(type),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _typeFilter = val;
                              });
                            }
                          },
                          dropdownColor:
                              isDark ? Color(0xFF1E1E1E) : Colors.white,
                          style: TextStyle(
                              color: isDark ? Colors.white : Colors.black),
                        ),
                        SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _sortOrder,
                          items: _sortOptions
                              .map((sort) => DropdownMenuItem(
                                    value: sort,
                                    child: Text(sort),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _sortOrder = val;
                              });
                            }
                          },
                          dropdownColor:
                              isDark ? Color(0xFF1E1E1E) : Colors.white,
                          style: TextStyle(
                              color: isDark ? Colors.white : Colors.black),
                        ),
                        SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _categoryFilter,
                          items: [
                            DropdownMenuItem(
                                value: 'All Categories',
                                child: Text('All Categories')),
                            ..._categories.map((c) => DropdownMenuItem(
                                value: c.name, child: Text(c.name))),
                            DropdownMenuItem(
                                value: 'Other', child: Text('Other')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _categoryFilter = val;
                              });
                            }
                          },
                          dropdownColor:
                              isDark ? Color(0xFF1E1E1E) : Colors.white,
                          style: TextStyle(
                              color: isDark ? Colors.white : Colors.black),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.chevron_left,
                              color: isDark ? Colors.white : Color(0xFF3B47F5)),
                          onPressed: () {
                            final prevMonth = DateTime(
                                _focusedDay.year, _focusedDay.month - 1, 1);
                            _onMonthChanged(prevMonth);
                          },
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              DateFormat('MMMM yyyy').format(_focusedDay),
                              style: TextStyle(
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
                            final nextMonth = DateTime(
                                _focusedDay.year, _focusedDay.month + 1, 1);
                            _onMonthChanged(nextMonth);
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Container(
                      constraints: BoxConstraints(
                        maxHeight: 350,
                        minHeight: 0,
                      ),
                      child: _filteredTransactions.isEmpty
                          ? Center(
                              child: Text(
                                'No transactions for this month.',
                                style: TextStyle(
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.grey[700]),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              physics: AlwaysScrollableScrollPhysics(),
                              itemCount: _filteredTransactions.length,
                              separatorBuilder: (context, index) => Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white24
                                      : Colors.grey[300]),
                              itemBuilder: (context, index) {
                                final t = _filteredTransactions[index];
                                final isIncome = t.type == 'income';
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: isIncome
                                        ? Colors.green.withAlpha(26)
                                        : Colors.red.withAlpha(26),
                                    child: Icon(
                                      isIncome
                                          ? Icons.arrow_upward
                                          : Icons.arrow_downward,
                                      color:
                                          isIncome ? Colors.green : Colors.red,
                                    ),
                                  ),
                                  title: Text(
                                    t.title,
                                    style: TextStyle(
                                      color:
                                          isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${DateFormat('MMM d, yyyy').format(t.date)}  •  ${t.category ?? 'Other'}',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.grey[600],
                                    ),
                                  ),
                                  trailing: Text(
                                    '${isIncome ? '+' : '-'}PKR ${t.amount.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      color:
                                          isIncome ? Colors.green : Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            // Calendar and Summary Card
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
                    Text(
                      'Daily Expense Tracker',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    SizedBox(height: 16),
                    TableCalendar(
                      firstDay: DateTime(2020, 1, 1),
                      lastDay: DateTime(2030, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (day) =>
                          isSameDay(_selectedDay, day),
                      onDaySelected: (selectedDay, focusedDay) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _focusedDay = focusedDay;
                          _calculateSummaryData();
                        });
                      },
                      calendarFormat: CalendarFormat.month,
                      calendarStyle: CalendarStyle(
                        todayDecoration: BoxDecoration(
                          color: Color(0xFF3B47F5).withAlpha(26),
                          shape: BoxShape.circle,
                        ),
                        selectedDecoration: BoxDecoration(
                          color: Color(0xFF3B47F5),
                          shape: BoxShape.circle,
                        ),
                        markerDecoration: BoxDecoration(
                          color: Color(0xFF3B47F5),
                          shape: BoxShape.circle,
                        ),
                        outsideDaysVisible: false,
                        defaultTextStyle: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        weekendTextStyle: TextStyle(
                          color: isDark ? Colors.red[300] : Colors.red,
                        ),
                      ),
                      headerStyle: HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                        leftChevronIcon: Icon(
                          Icons.chevron_left,
                          size: 20,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        rightChevronIcon: Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        titleTextStyle: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      calendarBuilders: CalendarBuilders(
                        dowBuilder: (context, day) {
                          if (day.weekday == DateTime.sunday) {
                            return Center(
                              child: Text(
                                'S',
                                style: TextStyle(
                                  color: isDark ? Colors.red[300] : Colors.red,
                                ),
                              ),
                            );
                          }
                          return null;
                        },
                      ),
                      eventLoader: (day) {
                        if (_expensesByDay[
                                    DateTime(day.year, day.month, day.day)] !=
                                null &&
                            _expensesByDay[
                                    DateTime(day.year, day.month, day.day)]! >
                                0) {
                          return [1];
                        }
                        return [];
                      },
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Summary for: ${_selectedDay != null ? DateFormat('MMMM d, yyyy').format(_selectedDay!) : ''}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    SizedBox(height: 8),
                    _buildSummaryCard(),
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

  Widget _buildSummaryCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      color: isDark ? Color(0xFF121212) : Color(0xFFF5F6FA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            _summaryRow('Today\'s Expenses:', _totalForSelectedDay),
            Divider(
                height: 16, color: isDark ? Colors.white24 : Colors.grey[300]),
            _summaryRow('Week Total:', _totalForWeek),
            Divider(
                height: 16, color: isDark ? Colors.white24 : Colors.grey[300]),
            _summaryRow('Month Total:', _totalForMonth),
            Divider(
                height: 16, color: isDark ? Colors.white24 : Colors.grey[300]),
            _summaryRow('Year Total:', _totalForYear),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, double value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? Colors.white70 : Colors.grey[700],
          ),
        ),
        Text(
          'PKR ${value.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3B47F5),
          ),
        ),
      ],
    );
  }
}
