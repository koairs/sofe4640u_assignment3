import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../theme.dart';
import '../utils/formatters.dart';

/// Lets the user enter a target cost, pick a date and select food items,
/// without letting the total go over the target.
class PlanOrderScreen extends StatefulWidget {
  const PlanOrderScreen({super.key});

  @override
  State<PlanOrderScreen> createState() => _PlanOrderScreenState();
}

class _PlanOrderScreenState extends State<PlanOrderScreen> {
  final _targetController = TextEditingController();
  final Set<int> _selectedIds = {};
  List<FoodItem> _items = [];
  DateTime? _date;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    debugPrint('PlanOrder initState');
    _loadItems();
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    final items = await DatabaseHelper.instance.getAllFoodItems();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  /// The target cost typed by the user, or null if the field is empty/invalid.
  double? get _targetCost => double.tryParse(_targetController.text.trim());

  /// Sum of the costs of all selected items.
  double get _total => _items
      .where((item) => _selectedIds.contains(item.id))
      .fold(0.0, (sum, item) => sum + item.cost);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    debugPrint('picked: $picked');
    if (picked != null) {
      setState(() {
        _date = picked;
      });
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Selects or unselects an item. Selecting is blocked if there is no
  /// target cost yet, or if the item would push the total over the target.
  void _toggleItem(FoodItem item, bool selected) {
    if (!selected) {
      setState(() {
        _selectedIds.remove(item.id);
      });
      return;
    }

    final target = _targetCost;
    if (target == null || target <= 0) {
      _showMessage('Enter a target cost first');
      return;
    }

    final newTotal = _total + item.cost;
    if (toCents(newTotal) > toCents(target)) {
      _showMessage(
        'Adding ${item.name} would go over your target by '
            '${formatCost(newTotal - target)}',
      );
      return;
    }

    setState(() {
      _selectedIds.add(item.id!);
    });
  }

  void _clearAll() {
    setState(() {
      _targetController.clear();
      _selectedIds.clear();
      _date = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan an Order'),
        actions: [
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.refresh),
            onPressed: _clearAll,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildInputs(),
          _buildSummary(),
          const Divider(height: 1),
          Expanded(child: _buildItemList()),
        ],
      ),
    );
  }

  Widget _buildInputs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          TextField(
            controller: _targetController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            // Only allow numbers with up to 2 decimal places.
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: const InputDecoration(
              labelText: 'Target cost per day',
              prefixText: '\$ ',
              border: OutlineInputBorder(),
            ),
            // Rebuild so the summary updates as the user types.
            onChanged: (_) => setState(() {}),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month,
                color: AppColors.lobsterRed),
            title: Text(_date == null ? 'Pick a date' : formatDate(_date!)),
            trailing: const Icon(Icons.chevron_right),
            onTap: _pickDate,
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final target = _targetCost;
    final total = _total;
    final overBudget = target != null && toCents(total) > toCents(target);
    final errorColor = Theme.of(context).colorScheme.error;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_selectedIds.length} items selected',
              style: const TextStyle(color: AppColors.deepNavy),
            ),
            const SizedBox(height: 4),
            Text(
              target == null
                  ? 'Total: ${formatCost(total)}'
                  : 'Total: ${formatCost(total)} of ${formatCost(target)}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: overBudget ? errorColor : AppColors.deepNavy,
              ),
            ),
            if (target != null && !overBudget)
              Text('Remaining: ${formatCost(target - total)}'),
            // Shown if the user lowers the target below the current total.
            if (overBudget)
              Text(
                'Over target. Remove some items or raise the target.',
                style: TextStyle(color: errorColor),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemList() {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        return CheckboxListTile(
          value: _selectedIds.contains(item.id),
          onChanged: (checked) => _toggleItem(item, checked ?? false),
          title: Text(item.name),
          secondary: Text(
            formatCost(item.cost),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  }
}