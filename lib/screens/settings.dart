import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:finance_tracker05/models/transaction.dart';
import 'package:finance_tracker05/models/financial_goal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finance_tracker05/screens/login_screen.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:finance_tracker05/services/database_service.dart';

// Define a custom accent color for destructive actions
const Color kDestructiveAccent =
    Color(0xFFE57373); // A pleasing, theme-contrasting red

class SettingsScreen extends StatelessWidget {
  final VoidCallback onThemeToggle;
  final bool isDarkMode;

  const SettingsScreen({
    super.key,
    required this.onThemeToggle,
    required this.isDarkMode,
  });

  Future<void> _clearData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Clear All Data'),
        content: Text(
            'Are you sure you want to clear all your transactions and goals? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFE57373)),
            child: Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('current_user');
      if (username != null) {
        await Hive.deleteBoxFromDisk('transactions_$username');
        await Hive.deleteBoxFromDisk('goals_$username');
        await Hive.deleteBoxFromDisk('settings_$username');
        await Hive.deleteBoxFromDisk('profile_$username');
        await Hive.deleteBoxFromDisk('budget_$username');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('All your data has been cleared.')),
      );
    }
  }

  // Export user data to a JSON file
  Future<void> _exportData(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_user');
    if (username == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No user is logged in.')),
      );
      return;
    }

    try {
      final db = DatabaseService(username);
      await db.init();
      final data = await db.exportAllData();
      final jsonStr = const JsonEncoder.withIndent('  ').convert(data);

      // Let user pick a directory; if cancelled, default to Downloads
      String? targetDir = await FilePicker.platform
          .getDirectoryPath(dialogTitle: 'Select folder to save export');

      Directory? downloadsDir;
      try {
        downloadsDir = await getDownloadsDirectory();
      } catch (_) {
        downloadsDir = null;
      }

      if (targetDir == null) {
        if (downloadsDir != null) {
          targetDir = downloadsDir.path;
        } else {
          final documents = await getApplicationDocumentsDirectory();
          targetDir = documents.path;
        }
      }

      final fileName =
          'finance_tracker_backup_${username}_${DateTime.now().toIso8601String().replaceAll(':', '-')}.json';
      final file = File('$targetDir/$fileName');
      await file.writeAsString(jsonStr);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported to ${file.path}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  // Import user data from a JSON file
  Future<void> _importData(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_user');
    if (username == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No user is logged in.')),
      );
      return;
    }

    try {
      final result = await FilePicker.platform
          .pickFiles(type: FileType.custom, allowedExtensions: ['json']);
      if (result == null || result.files.single.path == null) {
        return; // User canceled
      }
      final path = result.files.single.path!;
      final file = File(path);
      final contents = await file.readAsString();
      final Map<String, dynamic> data = json.decode(contents);

      final db = DatabaseService(username);
      await db.importAllData(data);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import successful.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    }
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Privacy Policy'),
        content: Text(
          'This app is built solely for keeping track of your personal finances. '
          'All data is stored locally on your device and is not shared with any external services. '
          'We respect your privacy and do not collect any personal information.',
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

  void _showTermsOfService(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Terms of Service'),
        content: Text(
          'This app is for personal use only. The data stored in the app may be fictional and is not verified. '
          'We are not responsible for any financial decisions made based on the data in this app. '
          'Please use this app responsibly and verify all financial information independently.',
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
                    'Settings',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Customize your app experience',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Settings Content
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildSettingsSection(
                  context,
                  'Appearance',
                  [
                    _buildSettingsItem(
                      context,
                      'Dark Mode',
                      'Enable dark theme',
                      Icons.dark_mode,
                      trailing: AnimatedSwitcher(
                        duration: Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: Switch(
                          key: ValueKey<bool>(isDarkMode),
                          value: isDarkMode,
                          onChanged: (value) {
                            onThemeToggle();
                          },
                          activeThumbColor: Color(0xFF3B47F5),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                _buildSettingsSection(
                  context,
                  'Data & Privacy',
                  [
                    _buildSettingsItem(
                      context,
                      'Export Data',
                      'Export your profile, transactions, budgets, and goals to JSON',
                      Icons.file_download,
                      onTap: () => _exportData(context),
                    ),
                    _buildSettingsItem(
                      context,
                      'Import Data',
                      'Import data from a previously exported JSON file',
                      Icons.file_upload,
                      onTap: () => _importData(context),
                    ),
                    _buildSettingsItem(
                      context,
                      'Privacy Policy',
                      'View privacy settings',
                      Icons.privacy_tip,
                      onTap: () => _showPrivacyPolicy(context),
                    ),
                    _buildSettingsItem(
                      context,
                      'Terms of Service',
                      'View terms and conditions',
                      Icons.description,
                      onTap: () => _showTermsOfService(context),
                    ),
                    _buildSettingsItem(
                      context,
                      'Clear Data',
                      'Delete all your data',
                      Icons.delete_forever,
                      onTap: () => _clearData(context),
                    ),
                    _buildSettingsItem(
                      context,
                      'Delete Profile',
                      'Delete your profile and all associated data',
                      Icons.person_remove,
                      onTap: () async {
                        final prefs = await SharedPreferences.getInstance();
                        final username = prefs.getString('current_user');
                        if (username == null) return;
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text('Delete Profile'),
                            content: Text(
                                'Are you sure you want to delete your profile and all associated data? This cannot be undone.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: kDestructiveAccent),
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await Hive.deleteBoxFromDisk(
                              'transactions_$username');
                          await Hive.deleteBoxFromDisk('goals_$username');
                          await Hive.deleteBoxFromDisk('settings_$username');
                          await Hive.deleteBoxFromDisk('profile_$username');
                          await Hive.deleteBoxFromDisk('budget_$username');
                          final usersBox = await Hive.openBox('users');
                          final userKey = usersBox.keys.firstWhere(
                            (key) {
                              final value = usersBox.get(key);
                              return value is Map &&
                                  value['username'] == username;
                            },
                            orElse: () => null,
                          );
                          if (userKey != null) {
                            await usersBox.delete(userKey);
                          }
                          await prefs.remove('current_user');
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => LoginScreen(onLoginSuccess: () {
                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                            builder: (_) => LoginScreen(
                                                onLoginSuccess: () {})),
                                      );
                                    })),
                            (route) => false,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(
      BuildContext context, String title, List<Widget> items) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      color: isDark ? Color(0xFF1E1E1E) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ),
          ...items,
        ],
      ),
    );
  }

  Widget _buildSettingsItem(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon, {
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      leading: Icon(
        icon,
        color: isDark ? Colors.white70 : Color(0xFF3B47F5),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: isDark ? Colors.white70 : Colors.grey[600],
          fontSize: 14,
        ),
      ),
      trailing: trailing ??
          Icon(
            Icons.chevron_right,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
      onTap: onTap,
    );
  }
}
