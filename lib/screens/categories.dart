import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finance_tracker05/services/database_service.dart';
import 'package:finance_tracker05/models/category.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late DatabaseService _db;
  List<Category> _categories = [];
  String? _username;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _username = prefs.getString('current_user');
    if (_username == null) return;
    _db = DatabaseService(_username!);
    await _db.init();
    _load();
  }

  void _load() {
    setState(() {
      _categories = _db.getAllCategories();
    });
  }

  Future<void> _addOrEditCategory({Category? category}) async {
    final controller = TextEditingController(text: category?.name ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? 'Add Category' : 'Edit Category'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: 'Category name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text('Save')),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      if (category == null) {
        await _db.addCategory(Category(id: _db.generateId(), name: result));
      } else {
        await _db.updateCategory(category.copyWith(name: result));
      }
      _load();
    }
  }

  Future<void> _deleteCategory(Category category) async {
    await _db.deleteCategory(category.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? Color(0xFF121212) : Color(0xFFF5F6FA),
      child: Column(
        children: [
          // Header card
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
                    'Categories',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Create and manage your own categories',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Content list + add button
          Expanded(
            child: Card(
              color: isDark ? Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Your Categories',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black)),
                        ElevatedButton.icon(
                          onPressed: () => _addOrEditCategory(),
                          icon: Icon(Icons.add, color: Colors.white),
                          label: Text('Add',
                              style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF3B47F5)),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                      height: 1,
                      color: isDark ? Colors.white24 : Colors.grey[300]),
                  Expanded(
                    child: _categories.isEmpty
                        ? Center(
                            child: Text(
                              'No categories yet. Tap Add to create one.',
                              style: TextStyle(
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.grey[700]),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.all(12),
                            itemBuilder: (context, index) {
                              final c = _categories[index];
                              return ListTile(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                title: Text(c.name,
                                    style: TextStyle(
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.edit,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.grey[700]),
                                      onPressed: () =>
                                          _addOrEditCategory(category: c),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.delete,
                                          color: Colors.red[400]),
                                      onPressed: () => _deleteCategory(c),
                                    ),
                                  ],
                                ),
                              );
                            },
                            separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color:
                                    isDark ? Colors.white24 : Colors.grey[300]),
                            itemCount: _categories.length,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
