import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:finance_tracker05/models/user_profile.dart';
import 'package:finance_tracker05/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finance_tracker05/screens/login_screen.dart';
import 'package:hive/hive.dart';
import 'package:finance_tracker05/screens/categories.dart';

class ProfileScreen extends StatefulWidget {
  final Function(String?)? onAvatarChanged;
  final VoidCallback? onOpenCategories;
  const ProfileScreen({super.key, this.onAvatarChanged, this.onOpenCategories});
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _username;
  DatabaseService? _databaseService;
  UserProfile? _profile;
  bool _loading = true;
  int? _selectedFallbackAvatar;
  final List<String> _languages = [
    'English',
    'Urdu',
    'Spanish',
    'French',
    'German'
  ];
  final List<IconData> _fallbackAvatars = [
    Icons.person,
    Icons.account_circle,
    Icons.account_box,
    Icons.face,
    Icons.emoji_emotions,
    Icons.pets,
    Icons.star,
    Icons.cake,
    Icons.sports_soccer,
    Icons.directions_bike,
    Icons.sports_basketball,
    Icons.sports_tennis,
    Icons.sports_volleyball,
    Icons.sports_handball,
    Icons.sports_kabaddi,
    Icons.sports_cricket,
    Icons.sports_golf,
    Icons.sports_hockey,
    Icons.sports_rugby,
    Icons.sports_martial_arts,
    Icons.sports_motorsports,
    Icons.sports_esports,
    Icons.sports_score,
    Icons.sports,
    Icons.emoji_events,
    Icons.emoji_food_beverage,
    Icons.emoji_nature,
    Icons.emoji_objects,
    Icons.emoji_symbols,
    Icons.emoji_transportation,
    Icons.emoji_people,
    Icons.emoji_flags,
    Icons.emoji_emotions_outlined,
    Icons.emoji_events_outlined,
    Icons.emoji_food_beverage_outlined,
    Icons.emoji_nature_outlined,
    Icons.emoji_objects_outlined,
    Icons.emoji_people_outlined,
    Icons.emoji_symbols_outlined,
    Icons.emoji_transportation_outlined,
    Icons.emoji_flags_outlined,
    Icons.emoji_emotions_rounded,
    Icons.emoji_events_rounded,
    Icons.emoji_food_beverage_rounded,
    Icons.emoji_nature_rounded,
    Icons.emoji_objects_rounded,
    Icons.emoji_people_rounded,
    Icons.emoji_symbols_rounded,
    Icons.emoji_transportation_rounded,
    Icons.emoji_flags_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _initUserAndData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initUserAndData() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_user');
    if (username != null) {
      setState(() {
        _username = username;
        _databaseService = DatabaseService(username);
      });
      await _loadProfile();
    }
    setState(() {
      _loading = false;
    });
  }

  Future<void> _loadProfile() async {
    if (_databaseService == null || _username == null) return;
    final profileBoxName = 'profile_${_username!}';
    final profileBox = await Hive.openBox<UserProfile>(profileBoxName);
    final profile = profileBox.get('current_user');
    if (profile == null) {
      _profile = UserProfile(
        name: _username!,
        email: '',
        phone: '',
        language: 'English',
      );
      await profileBox.put('current_user', _profile!);
    } else {
      _profile = profile;
    }
    setState(() {});
  }

  Future<void> _saveProfile() async {
    if (_databaseService == null || _username == null) return;
    final profileBoxName = 'profile_${_username!}';
    final profileBox = await Hive.openBox<UserProfile>(profileBoxName);
    await profileBox.put('current_user', _profile!);
    if (widget.onAvatarChanged != null) {
      widget.onAvatarChanged!(_profile!.avatarPath);
    }
  }

  Future<void> _editField(
      String label, String value, Function(String) onSave) async {
    final controller = TextEditingController(text: value);
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: label),
          keyboardType: label == 'Phone'
              ? TextInputType.phone
              : label == 'Email'
                  ? TextInputType.emailAddress
                  : TextInputType.text,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                onSave(controller.text);
                Navigator.pop(context);
              }
            },
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _editDropdown(String label, String value, List<String> options,
      Function(String) onSave) async {
    String selected = value;
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Select $label'),
        content: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          items: options
              .map((opt) => DropdownMenuItem(
                    value: opt,
                    child: Text(opt),
                  ))
              .toList(),
          onChanged: (val) {
            if (val != null) selected = val;
            setState(() {});
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              onSave(selected);
              _saveProfile();
              Navigator.pop(context);
            },
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImageOrIcon() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          _profile = _profile!.copyWith(avatarPath: picked.path);
          _selectedFallbackAvatar = null;
        });
        _saveProfile();
        return;
      }
    } catch (e) {
      // image_picker not available or failed
    }
    // Fallback: let user pick from icons
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Choose an Avatar'),
        content: SizedBox(
          width: 300,
          height: 200,
          child: GridView.count(
            crossAxisCount: 5,
            children: List.generate(_fallbackAvatars.length, (i) {
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedFallbackAvatar = i;
                    _profile = _profile!.copyWith(avatarPath: null);
                  });
                  _saveProfile();
                  Navigator.pop(context);
                },
                child: CircleAvatar(
                  backgroundColor: _selectedFallbackAvatar == i
                      ? Colors.blue[100]
                      : Colors.grey[200],
                  child:
                      Icon(_fallbackAvatars[i], size: 32, color: Colors.blue),
                ),
              );
            }),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text('Cancel')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _profile == null) {
      return Center(child: CircularProgressIndicator());
    }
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
                    'Profile',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Manage your account settings',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Avatar and User Info Card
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
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pickImageOrIcon,
                          child: _profile!.avatarPath != null
                              ? CircleAvatar(
                                  radius: 50,
                                  backgroundColor: isDark
                                      ? Colors.white24
                                      : Colors.grey[200],
                                  backgroundImage:
                                      FileImage(File(_profile!.avatarPath!)),
                                )
                              : CircleAvatar(
                                  radius: 50,
                                  backgroundColor: isDark
                                      ? Colors.white24
                                      : Colors.grey[200],
                                  child: _selectedFallbackAvatar != null
                                      ? Icon(
                                          _fallbackAvatars[
                                              _selectedFallbackAvatar!],
                                          size: 50,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.blue)
                                      : Icon(Icons.person,
                                          size: 50,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black87),
                                ),
                        ),
                        SizedBox(height: 16),
                        Text(_profile!.name,
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black)),
                        Text(_profile!.email,
                            style: TextStyle(
                                fontSize: 16,
                                color: isDark
                                    ? Colors.white70
                                    : Colors.grey[600])),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          // Main Content (Personal Info and Preferences)
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildProfileSection(context, 'Personal Information', [
                  _buildProfileItem(
                      context, 'Full Name', _profile!.name, Icons.person,
                      (val) {
                    setState(() {
                      _profile = _profile!.copyWith(name: val);
                    });
                    _saveProfile();
                  }),
                  _buildProfileItem(
                      context, 'Email', _profile!.email, Icons.email, (val) {
                    setState(() {
                      _profile = _profile!.copyWith(email: val);
                    });
                    _saveProfile();
                  }),
                  _buildProfileItem(
                      context, 'Phone', _profile!.phone, Icons.phone, (val) {
                    setState(() {
                      _profile = _profile!.copyWith(phone: val);
                    });
                    _saveProfile();
                  }),
                ]),
                SizedBox(height: 16),
                _buildProfileSection(context, 'Preferences', [
                  _buildCurrencyPreference(context),
                  ListTile(
                    leading: Icon(Icons.category,
                        color: isDark ? Colors.white70 : Colors.black87),
                    title: Text('Categories',
                        style: TextStyle(
                            color: isDark ? Colors.white70 : Colors.grey[600],
                            fontSize: 14)),
                    subtitle: Text('Manage your categories',
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.w500)),
                    trailing: Icon(Icons.chevron_right,
                        color: isDark ? Colors.white70 : Colors.black87),
                    onTap: () {
                      if (widget.onOpenCategories != null) {
                        widget.onOpenCategories!();
                      } else {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => CategoriesScreen()));
                      }
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.language,
                        color: isDark ? Colors.white70 : Colors.black87),
                    title: Text('Language',
                        style: TextStyle(
                            color: isDark ? Colors.white70 : Colors.grey[600],
                            fontSize: 14)),
                    subtitle: Text('English',
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.w500)),
                  ),
                ]),
                SizedBox(height: 32),
                ElevatedButton.icon(
                  icon: Icon(Icons.logout),
                  label: Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('current_user');
                    // Restart app to show login
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                          builder: (_) => LoginScreen(onLoginSuccess: () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          LoginScreen(onLoginSuccess: () {
                                            // This is a placeholder and should be replaced with the actual root widget
                                          })),
                                );
                              })),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection(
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
            child: Text(title,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black)),
          ),
          ...items,
        ],
      ),
    );
  }

  Widget _buildProfileItem(BuildContext context, String label, String value,
      IconData icon, Function(String) onEdit) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: Icon(icon, color: isDark ? Colors.white70 : Colors.black87),
      title: Text(label,
          style: TextStyle(
              color: isDark ? Colors.white70 : Colors.grey[600], fontSize: 14)),
      subtitle: Text(value,
          style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.w500)),
      trailing:
          Icon(Icons.edit, color: isDark ? Colors.white70 : Colors.black87),
      onTap: () => _editField(label, value, onEdit),
    );
  }

  Widget _buildCurrencyPreference(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark ? Colors.white24 : Colors.blue[50],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'RS',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: isDark ? Colors.white : Colors.blue,
          ),
        ),
      ),
      title: Text('Currency',
          style: TextStyle(
              color: isDark ? Colors.white70 : Colors.grey[600], fontSize: 14)),
      subtitle: Text('Pakistan Rupee (PKR)',
          style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.w500)),
    );
  }
}
