import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:finance_tracker05/models/transaction.dart';
import 'package:finance_tracker05/models/financial_goal.dart';
import 'package:finance_tracker05/models/user_profile.dart';
import 'package:finance_tracker05/models/budget.dart';
import 'package:finance_tracker05/services/database_service.dart';
import 'package:finance_tracker05/models/category.dart';
import 'screens/settings.dart';
import 'screens/reports.dart';
import 'screens/home.dart';
import 'screens/income.dart';
import 'screens/expenses.dart';
import 'screens/goals.dart';
import 'screens/profile.dart';
import 'screens/login_screen.dart';
import 'screens/categories.dart';
import 'dart:io';

const String APP_VERSION = '1.0.0';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // Register adapters
  Hive.registerAdapter(TransactionAdapter());
  Hive.registerAdapter(FinancialGoalAdapter());
  Hive.registerAdapter(UserProfileAdapter());
  Hive.registerAdapter(BudgetAdapter());
  Hive.registerAdapter(CategoryAdapter());

  // Check if we need to clear data (first run or version mismatch)
  final prefs = await SharedPreferences.getInstance();
  final lastVersion = prefs.getString('app_version');

  if (lastVersion == null || lastVersion != APP_VERSION) {
    // Only set the app version, do not delete any boxes
    await prefs.setString('app_version', APP_VERSION);
  }

  runApp(FinanceTrackerRoot());
}

class FinanceTrackerRoot extends StatefulWidget {
  const FinanceTrackerRoot({super.key});

  @override
  State<FinanceTrackerRoot> createState() => _FinanceTrackerRootState();
}

class _FinanceTrackerRootState extends State<FinanceTrackerRoot> {
  bool _isLoggedIn = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isLoggedIn = prefs.getString('current_user') != null;
      _loading = false;
    });
  }

  void _onLoginSuccess() {
    setState(() {
      _isLoggedIn = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return _isLoggedIn
        ? FinanceTrackerApp()
        : MaterialApp(
            debugShowCheckedModeBanner: false,
            home: LoginScreen(onLoginSuccess: _onLoginSuccess),
          );
  }
}

class FinanceTrackerApp extends StatefulWidget {
  const FinanceTrackerApp({super.key});

  @override
  _FinanceTrackerAppState createState() => _FinanceTrackerAppState();
}

class _FinanceTrackerAppState extends State<FinanceTrackerApp> {
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    });
  }

  void toggleTheme() async {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('isDarkMode', _isDarkMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Finance Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: Color(0xFF3B47F5),
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor:
            _isDarkMode ? Color(0xFF121212) : Color(0xFFF5F6FA),
        cardColor: _isDarkMode ? Color(0xFF1E1E1E) : Colors.white,
        appBarTheme: AppBarTheme(
          backgroundColor: _isDarkMode ? Color(0xFF1E1E1E) : Color(0xFF3B47F5),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: _isDarkMode ? Color(0xFF1E1E1E) : Color(0xFF3B47F5),
          selectedItemColor: Colors.white,
          unselectedItemColor: _isDarkMode ? Colors.grey[400] : Colors.white70,
        ),
        textTheme: _isDarkMode
            ? ThemeData.dark().textTheme
            : ThemeData.light().textTheme,
        colorScheme: _isDarkMode
            ? ColorScheme.dark(
                primary: Color(0xFF3B47F5),
                secondary: Color(0xFF3B47F5),
                surface: Color(0xFF1E1E1E),
              )
            : ColorScheme.light(
                primary: Color(0xFF3B47F5),
                secondary: Color(0xFF3B47F5),
                surface: Colors.white,
              ),
      ),
      home: MainScreen(
        isDarkMode: _isDarkMode,
        onThemeToggle: toggleTheme,
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onThemeToggle;

  const MainScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeToggle,
  });

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  int _navBarIndex = 0;
  late final List<Widget> _screens;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _avatarPath;

  final DateTime _incomeMonth = DateTime.now(); // For IncomeScreen
  final DateTime _expensesMonth = DateTime.now(); // For ExpensesScreen

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    _screens = [
      HomeScreen(onNavigate: (index) {
        setState(() {
          _currentIndex = index;
          _navBarIndex = index;
        });
      }),
      IncomeScreen(),
      ExpensesScreen(),
      FinancialGoalsScreen(),
      ReportsScreen(),
      ProfileScreen(onAvatarChanged: (path) {
        setState(() => _avatarPath = path);
      }, onOpenCategories: () {
        setState(() {
          _currentIndex = 7; // Categories screen index
        });
      }),
      SettingsScreen(
          onThemeToggle: widget.onThemeToggle, isDarkMode: widget.isDarkMode),
      CategoriesScreen(),
    ];
  }

  Future<void> _loadAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _avatarPath = prefs.getString('profile_avatar');
    });
  }

  void _showProfileMenu(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero),
            ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(
      context: context,
      position: position,
      color: isDark ? Color(0xFF1E1E1E) : Colors.white,
      items: [
        PopupMenuItem<String>(
          value: 'profile',
          child: Row(
            children: [
              Icon(Icons.person,
                  color: isDark ? Colors.white70 : Colors.black87),
              SizedBox(width: 12),
              Text(
                'Profile',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'settings',
          child: Row(
            children: [
              Icon(Icons.settings,
                  color: isDark ? Colors.white70 : Colors.black87),
              SizedBox(width: 12),
              Text(
                'Settings',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout,
                  color: isDark ? Colors.white70 : Colors.black87),
              SizedBox(width: 12),
              Text(
                'Logout',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value != null) {
        switch (value) {
          case 'profile':
            setState(() => _currentIndex = 6); // Profile screen index
            break;
          case 'settings':
            setState(() => _currentIndex = 7); // Settings screen index
            break;
          case 'logout':
            // TODO: Implement logout functionality
            break;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(_getTitle(_currentIndex)),
        backgroundColor: isDark ? Color(0xFF1E1E1E) : Color(0xFF3B47F5),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.settings),
            onPressed: () {
              setState(() {
                _currentIndex = 6; // Show Settings screen
                // Do NOT update _navBarIndex
              });
            },
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navBarIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
            _navBarIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.white,
        unselectedItemColor: isDark ? Colors.grey[400] : Colors.white70,
        backgroundColor: isDark ? Color(0xFF1E1E1E) : Color(0xFF3B47F5),
        showSelectedLabels: true,
        showUnselectedLabels: true,
        iconSize: 28,
        selectedFontSize: 13,
        unselectedFontSize: 12,
        elevation: 12,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.arrow_upward),
            label: 'Income',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.arrow_downward),
            label: 'Expenses',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.flag),
            label: 'Goals',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  String _getTitle(int index) {
    switch (index) {
      case 0:
        return 'Home';
      case 1:
        return 'Income';
      case 2:
        return 'Expenses';
      case 3:
        return 'Financial Goals';
      case 4:
        return 'Reports';
      case 5:
        return 'Profile';
      case 6:
        return 'Settings';
      case 7:
        return 'Categories';
      default:
        return 'Finance Tracker';
    }
  }

  Widget _buildDrawer() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Drawer(
      backgroundColor: isDark ? Color(0xFF1E1E1E) : Colors.white,
      child: ListView(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(
              "Finance Tracker",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            accountEmail: Text(" "),
            decoration: BoxDecoration(
              color: isDark ? Color(0xFF3B47F5) : Color(0xFF3B47F5),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: isDark ? Colors.white24 : Colors.white,
              child: Icon(
                Icons.account_balance_wallet,
                color: isDark ? Color(0xFF3B47F5) : Color(0xFF3B47F5),
                size: 40,
              ),
            ),
          ),
          ...[
            'Home',
            'Income',
            'Expenses',
            'Financial Goals',
            'Reports',
            'Profile',
            'Settings',
            'Categories'
          ].asMap().entries.map((entry) => Column(
                children: [
                  ListTile(
                    leading: Icon(
                      _getIcon(entry.key),
                      color: isDark ? Colors.white70 : Color(0xFF3B47F5),
                    ),
                    title: Text(
                      entry.value,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        _currentIndex = entry.key;
                        if (entry.key < 6) {
                          _navBarIndex = entry.key;
                        }
                      });
                      Navigator.pop(context);
                    },
                  ),
                  if (entry.key != 7)
                    Divider(
                        height: 1,
                        color: isDark ? Colors.white24 : Colors.grey[300]),
                ],
              )),
        ],
      ),
    );
  }

  IconData _getIcon(int index) {
    switch (index) {
      case 0:
        return Icons.home;
      case 1:
        return Icons.arrow_upward;
      case 2:
        return Icons.arrow_downward;
      case 3:
        return Icons.flag;
      case 4:
        return Icons.bar_chart;
      case 5:
        return Icons.person;
      case 6:
        return Icons.settings;
      case 7:
        return Icons.category;
      default:
        return Icons.error;
    }
  }
}
