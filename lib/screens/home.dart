import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:finance_tracker05/models/transaction.dart';
import 'package:finance_tracker05/models/financial_goal.dart';
import 'package:finance_tracker05/services/database_service.dart';
import 'package:finance_tracker05/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  final Function(int) onNavigate;

  const HomeScreen({
    super.key,
    required this.onNavigate,
  });

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _username;
  DatabaseService? _databaseService;
  List<Transaction> _recentTransactions = [];
  List<FinancialGoal> _financialGoals = [];
  Map<String, double> _monthlyStats = {
    'Monthly Income': 0.0,
    'Monthly Expenses': 0.0,
    'Remaining Budget': 0.0,
    'Total Balance': 0.0,
  };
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
      await _loadData();
      await _loadUserProfile();
    }
  }

  Future<void> _loadData() async {
    if (_databaseService == null) return;
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    // Load recent transactions
    final allTransactions = _databaseService!.getAllTransactions();
    _recentTransactions = allTransactions
        .where(
            (t) => t.date.isAfter(startOfMonth) && t.date.isBefore(endOfMonth))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    _recentTransactions = _recentTransactions.take(3).toList();

    // Load financial goals
    _financialGoals = await _databaseService!.getGoals();

    // Calculate monthly stats
    final monthlyIncome = allTransactions
        .where((t) =>
            t.type == 'income' &&
            t.date.isAfter(startOfMonth) &&
            t.date.isBefore(endOfMonth))
        .fold(0.0, (sum, t) => sum + t.amount);

    final monthlyExpenses = allTransactions
        .where((t) =>
            t.type == 'expense' &&
            t.date.isAfter(startOfMonth) &&
            t.date.isBefore(endOfMonth))
        .fold(0.0, (sum, t) => sum + t.amount);

    final totalBalance = allTransactions
            .where((t) => t.type == 'income')
            .fold(0.0, (sum, t) => sum + t.amount) -
        allTransactions
            .where((t) => t.type == 'expense')
            .fold(0.0, (sum, t) => sum + t.amount);

    setState(() {
      _monthlyStats = {
        'Monthly Income': monthlyIncome,
        'Monthly Expenses': monthlyExpenses,
        'Remaining Budget': monthlyIncome - monthlyExpenses,
        'Total Balance': totalBalance,
      };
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMonthlyOverview(context),
          SizedBox(height: 20),
          _buildRecentTransactions(context),
          SizedBox(height: 20),
          _buildFinancialGoals(context),
        ],
      ),
    );
  }

  Widget _buildMonthlyOverview(BuildContext context) {
    final now = DateTime.now();
    final monthYear = DateFormat('MMMM yyyy').format(now);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: isDark ? Color(0xFF18191A) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: EdgeInsets.all(0),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Financial Overview',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? Color(0xFF23234B)
                    : Color(0xFF3B47F5).withAlpha(26),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                monthYear,
                style: TextStyle(
                  color: isDark ? Color(0xFF6C7AFF) : Color(0xFF3B47F5),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: 16),
            _buildOverviewTile(
              context,
              icon: Icons.arrow_upward,
              label: 'Monthly Income',
              value: _monthlyStats['Monthly Income']!,
              color: Colors.green,
              bgColor: isDark ? Color(0xFF234022) : Colors.green[50]!,
              onTap: () => widget.onNavigate(1),
              showChevron: true,
              isDark: isDark,
            ),
            SizedBox(height: 12),
            _buildOverviewTile(
              context,
              icon: Icons.arrow_downward,
              label: 'Monthly Expenses',
              value: _monthlyStats['Monthly Expenses']!,
              color: Colors.red,
              bgColor: isDark ? Color(0xFF3B2323) : Colors.red[50]!,
              onTap: () => widget.onNavigate(2),
              showChevron: true,
              isDark: isDark,
            ),
            SizedBox(height: 12),
            _buildOverviewTile(
              context,
              icon: Icons.account_balance_wallet,
              label: 'Remaining Budget',
              value: _monthlyStats['Remaining Budget']!,
              color: Colors.blue,
              bgColor: isDark ? Color(0xFF1A2636) : Colors.blue[50]!,
              onTap: null,
              showChevron: false,
              isDark: isDark,
            ),
            SizedBox(height: 12),
            _buildOverviewTile(
              context,
              icon: Icons.account_balance,
              label: 'Total Balance',
              value: _monthlyStats['Total Balance']!,
              color: Colors.purple,
              bgColor: isDark ? Color(0xFF2D223B) : Colors.purple[50]!,
              onTap: null,
              showChevron: false,
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTile(BuildContext context,
      {required IconData icon,
      required String label,
      required double value,
      required Color color,
      required Color bgColor,
      VoidCallback? onTap,
      required bool showChevron,
      required bool isDark}) {
    String displayValue = '₨${value.toStringAsFixed(0)}';
    final titleColor = isDark ? Colors.white70 : Colors.black87;
    Widget tile = Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(32),
            ),
            padding: EdgeInsets.all(10),
            child: Icon(icon, color: color, size: 28),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  displayValue,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          if (showChevron)
            Icon(Icons.chevron_right, color: color.withOpacity(0.7)),
        ],
      ),
    );
    if (onTap != null) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: tile,
      );
    } else {
      return tile;
    }
  }

  Widget _buildRecentTransactions(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Transactions',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            TextButton(
              onPressed: () => widget.onNavigate(4),
              child: Text('View All'),
            ),
          ],
        ),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: _recentTransactions.length,
            separatorBuilder: (context, index) => Divider(
                height: 1, color: isDark ? Colors.white24 : Colors.grey[300]),
            itemBuilder: (context, index) {
              final transaction = _recentTransactions[index];
              final isIncome = transaction.type == 'income';
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: isIncome
                      ? Colors.green.withAlpha(26)
                      : Colors.red.withAlpha(26),
                  child: Icon(
                    isIncome ? Icons.arrow_upward : Icons.arrow_downward,
                    color: isIncome ? Colors.green : Colors.red,
                  ),
                ),
                title: Text(
                  transaction.title,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                subtitle: Text(
                  DateFormat('MMM d, yyyy').format(transaction.date),
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.grey[600],
                  ),
                ),
                trailing: Text(
                  (isIncome ? '+' : '-') + transaction.getFormattedAmount(),
                  style: TextStyle(
                    color: isIncome ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFinancialGoals(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Show only the 3 most recent goals, sorted by targetDate descending
    final List<FinancialGoal> recentGoals = List.from(_financialGoals)
      ..sort((a, b) => b.targetDate.compareTo(a.targetDate));
    final List<FinancialGoal> displayGoals = recentGoals.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Financial Goals',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            TextButton(
              onPressed: () => widget.onNavigate(3),
              child: Text('View All'),
            ),
          ],
        ),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: displayGoals.length,
            separatorBuilder: (context, index) => SizedBox(height: 12),
            itemBuilder: (context, index) {
              final goal = displayGoals[index];
              final progress =
                  goal.target == 0 ? 0.0 : goal.current / goal.target;
              final isCompleted = goal.current >= goal.target;
              return Container(
                decoration: BoxDecoration(
                  color: isDark ? Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.02),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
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
                                  : (isDark ? Colors.white : Colors.black),
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        if (isCompleted)
                          Padding(
                            padding: const EdgeInsets.only(left: 8.0),
                            child:
                                Icon(Icons.check_circle, color: Colors.green),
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
                                color:
                                    isDark ? Colors.white70 : Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              goal.getFormattedCurrent(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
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
                                color:
                                    isDark ? Colors.white70 : Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              goal.getFormattedTarget(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFF3B47F5)),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '${(progress * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF3B47F5),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
