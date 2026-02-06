import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finance_tracker05/models/user_profile.dart';
import '../main.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  const LoginScreen({super.key, required this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _error;
  bool _obscurePassword = true;
  List<String> _savedUsernames = [];

  @override
  void initState() {
    super.initState();
    _loadSavedUsernames();
  }

  Future<void> _loadSavedUsernames() async {
    final usersBox = await Hive.openBox('users');
    setState(() {
      _savedUsernames = usersBox.values
          .whereType<Map>()
          .map((u) => u['username'] as String)
          .toList();
    });
  }

  void _showSavedAccountsDialog() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Saved Accounts'),
        content: SizedBox(
          width: 300,
          child: _savedUsernames.isEmpty
              ? Text('No saved accounts.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _savedUsernames.length,
                  itemBuilder: (context, index) {
                    final username = _savedUsernames[index];
                    return ListTile(
                      leading: Icon(Icons.account_circle),
                      title: Text(username),
                      onTap: () {
                        Navigator.pop(context);
                        setState(() {
                          _usernameController.text = username;
                        });
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showForgotPasswordDialog() async {
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();
    String? error;
    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Reset Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: usernameController,
                    decoration: InputDecoration(labelText: 'Username'),
                  ),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: InputDecoration(labelText: 'New Password'),
                  ),
                  if (error != null) ...[
                    SizedBox(height: 8),
                    Text(error!, style: TextStyle(color: Colors.red)),
                  ]
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final username = usernameController.text.trim();
                    final newPassword = passwordController.text;
                    if (username.isEmpty || newPassword.isEmpty) {
                      setState(() {
                        error = 'Both fields required.';
                      });
                      return;
                    }
                    final usersBox = await Hive.openBox('users');
                    final userKey = usersBox.keys.firstWhere(
                      (key) {
                        final value = usersBox.get(key);
                        return value is Map && value['username'] == username;
                      },
                      orElse: () => null,
                    );
                    if (userKey == null) {
                      setState(() {
                        error = 'User not found.';
                      });
                      return;
                    }
                    final user = usersBox.get(userKey) as Map;
                    user['passwordHash'] = _hashPassword(newPassword);
                    await usersBox.put(userKey, user);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Password reset for $username.')),
                    );
                  },
                  child: Text('Reset'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  // UserAuth as a Map<String, dynamic> for Hive

  Future<void> _login() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final usersBox = await Hive.openBox('users');
    final user = usersBox.values.whereType<Map>().firstWhere(
          (u) =>
              u['username'] == username &&
              u['passwordHash'] == _hashPassword(password),
          orElse: () => <String, dynamic>{},
        );
    if (user.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('current_user', username);
      // Robust navigation: replace login screen with main app
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => FinanceTrackerApp()),
      );
    } else {
      setState(() {
        _error = 'Invalid username or password';
        _isLoading = false;
      });
    }
  }

  Future<void> _createAccount() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _error = 'Username and password required';
        _isLoading = false;
      });
      return;
    }
    final usersBox = await Hive.openBox('users');
    final exists =
        usersBox.values.whereType<Map>().any((u) => u['username'] == username);
    if (exists) {
      setState(() {
        _error = 'Username already exists';
        _isLoading = false;
      });
      return;
    }
    final user = {
      'username': username,
      'passwordHash': _hashPassword(password)
    };
    await usersBox.add(user);
    // Create default UserProfile for this user in their own profile box
    final profileBoxName = 'profile_$username';
    final profileBox = await Hive.openBox<UserProfile>(profileBoxName);
    final defaultProfile = UserProfile(
      name: username,
      email: '',
      phone: '',
      language: 'English',
    );
    await profileBox.put('current_user', defaultProfile);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_user', username);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => FinanceTrackerApp()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.brightness == Brightness.dark
          ? const Color(0xFF181A20)
          : const Color(0xFFF5F6FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.account_balance_wallet_rounded,
                  size: 64, color: theme.primaryColor),
              const SizedBox(height: 16),
              Text(
                'Finance Tracker',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.primaryColor,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 32),
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Saved Accounts Button
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _showSavedAccountsDialog,
                            icon: Icon(Icons.account_circle_outlined),
                            label: Text('Saved Accounts'),
                          ),
                        ),
                        TextFormField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            labelText: 'Username',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline_rounded),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                        ),
                        // Forgot Password Button
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showForgotPasswordDialog,
                            child: Text('Forgot Password?'),
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_error != null) ...[
                          Text(_error!,
                              style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 12),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  backgroundColor: theme.primaryColor,
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white),
                                      )
                                    : Text('Login',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white)),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _isLoading ? null : _createAccount,
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  side: BorderSide(color: theme.primaryColor),
                                ),
                                child: const Text('Create Account',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
