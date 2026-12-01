import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import 'food_item_dialog.dart';

/// Shows every food item in the database, and lets the user
/// add, edit and delete items.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _db = DatabaseHelper.instance;
  List<FoodItem> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    debugPrint('Menu initState');
    _db.foodItemsChanged.addListener(_loadItems);
    _loadItems();
  }

  @override
  void dispose() {
    _db.foodItemsChanged.removeListener(_loadItems);
    super.dispose();
  }

  Future<void> _loadItems() async {
    try {
      final items = await _db.getAllFoodItems();
      debugPrint('loaded ${items.length} items');
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addItem() async {
    final newItem = await showDialog<FoodItem>(
      context: context,
      builder: (_) => const FoodItemDialog(),
    );
    if (newItem == null) return; // cancelled
    await _db.insertFoodItem(newItem);
    debugPrint('added ${newItem.name}');
    if (mounted) _showMessage('${newItem.name} added');
  }

  Future<void> _editItem(FoodItem item) async {
    final updated = await showDialog<FoodItem>(
      context: context,
      builder: (_) => FoodItemDialog(item: item),
    );
    if (updated == null) return; // cancelled
    await _db.updateFoodItem(updated);
    debugPrint('updated ${updated.name}');
    if (mounted) _showMessage('${updated.name} updated');
  }

  Future<void> _confirmDelete(FoodItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text(
          '${item.name} will be removed from the menu. '
              'Saved plans that include it will skip it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    debugPrint('confirmed: $confirmed');
    if (confirmed != true) return;
    await _db.deleteFoodItem(item.id!);
    if (mounted) _showMessage('${item.name} deleted');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Red Lobster Orders')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('Could not load menu: $_error'))
          : _items.isEmpty
          ? _buildEmpty()
          : _buildList(),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add item',
        onPressed: _addItem,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppLogo(size: 120),
          SizedBox(height: 16),
          Text('No menu items yet. Tap + to add one.',
              style: TextStyle(fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      // Extra bottom padding so the + button doesn't cover the last item.
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
      itemCount: _items.length + 1, // +1 for the header row
      itemBuilder: (context, index) {
        if (index == 0) return _MenuHeader(itemCount: _items.length);
        final item = _items[index - 1];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.restaurant_menu,
                color: AppColors.lobsterRed),
            title: Text(item.name),
            subtitle: Text(
              formatCost(item.cost),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.deepNavy,
              ),
            ),
            onTap: () => _editItem(item),
            onLongPress: () => _confirmDelete(item),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit),
                  onPressed: () => _editItem(item),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(item),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Banner at the top of the menu with the logo, item count and a hint.
class _MenuHeader extends StatelessWidget {
  final int itemCount;

  const _MenuHeader({required this.itemCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          const AppLogo(size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Our Menu',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.lobsterRed,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text('$itemCount items'),
                const Text(
                  'Tap to edit • long-press to delete',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}