import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';
import '../theme.dart';
import '../utils/formatters.dart';

/// Lets the user enter a target cost, pick a date and select food items
/// without going over the target, then save it as an order plan.
/// If [editingPlan] is given, the screen edits that plan instead.
class PlanOrderScreen extends StatefulWidget {
  final OrderPlan? editingPlan;

  const PlanOrderScreen({super.key, this.editingPlan});

  @override
  State<PlanOrderScreen> createState() => _PlanOrderScreenState();
}

class _PlanOrderScreenState extends State<PlanOrderScreen> {
  final _db = DatabaseHelper.instance;
  final _targetController = TextEditingController();
  final Set<int> _selectedIds = {};
  List<FoodItem> _items = [];
  DateTime? _date;
  bool _loading = true;
  bool _saving = false;

  bool get _isEditing => widget.editingPlan != null;

  @override
  void initState() {
    super.initState();
    debugPrint('PlanOrder initState (editing: $_isEditing)');

    // In edit mode, pre-fill the form with the plan being edited.
    final plan = widget.editingPlan;
    if (plan != null) {
      _targetController.text = plan.targetCost.toStringAsFixed(2);
      _date = DateTime.parse(plan.date); // parses yyyy-MM-dd
      _selectedIds.addAll(plan.itemIds);
    }

    // Reload the item list whenever the menu is changed.
    _db.foodItemsChanged.addListener(_loadItems);
    _loadItems();
  }

  @override
  void dispose() {
    _db.foodItemsChanged.removeListener(_loadItems);
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    final items = await _db.getAllFoodItems();
    if (!mounted) return;
    setState(() {
      _items = items;
      // Drop any selected item that was deleted from the menu.
      final existingIds = items.map((item) => item.id).toSet();
      _selectedIds.removeWhere((id) => !existingIds.contains(id));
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

  /// Asks before overwriting a different plan that already uses this date.
  Future<bool> _confirmReplace(String dateText) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Replace plan?'),
        content: Text('A plan for $dateText already exists. Replace it?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// Validates the inputs, then saves the plan.
  /// - New plan: inserts it (or replaces the plan already on that date).
  /// - Editing: updates the plan; if its date was moved onto another
  ///   plan's date, that other plan is replaced.
  Future<void> _savePlan() async {
    final target = _targetCost;
    if (target == null || target <= 0) {
      _showMessage('Enter a target cost first');
      return;
    }
    if (_date == null) {
      _showMessage('Pick a date first');
      return;
    }
    if (_selectedIds.isEmpty) {
      _showMessage('Select at least one item');
      return;
    }
    if (toCents(_total) > toCents(target)) {
      _showMessage('Your selection is over the target cost');
      return;
    }

    setState(() => _saving = true);
    try {
      final dateText = formatDate(_date!);
      final itemIds = _selectedIds.toList()..sort();
      final editing = widget.editingPlan;

      // Is a *different* plan already saved on this date?
      final existing = await _db.getOrderPlanByDate(dateText);
      if (!mounted) return;
      final conflict = existing != null && existing.id != editing?.id;
      if (conflict) {
        final replace = await _confirmReplace(dateText);
        if (!replace) return;
      }

      if (editing != null) {
        // Remove the other plan first, because each date must be unique.
        if (conflict) await _db.deleteOrderPlan(existing!.id!);
        await _db.updateOrderPlan(OrderPlan(
          id: editing.id,
          date: dateText,
          targetCost: target,
          itemIds: itemIds,
        ));
      } else if (conflict) {
        await _db.updateOrderPlan(OrderPlan(
          id: existing!.id,
          date: dateText,
          targetCost: target,
          itemIds: itemIds,
        ));
      } else {
        await _db.insertOrderPlan(OrderPlan(
          date: dateText,
          targetCost: target,
          itemIds: itemIds,
        ));
      }

      debugPrint('saved plan for $dateText: $itemIds');
      if (!mounted) return;
      if (_isEditing) {
        Navigator.pop(context, true); // back to Saved Plans
      } else {
        _showMessage('Order plan saved for $dateText');
        _clearAll();
      }
    } catch (e) {
      debugPrint('save failed: $e');
      if (mounted) _showMessage('Could not save the plan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Order Plan' : 'Plan an Order'),
        actions: [
          if (!_isEditing)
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
          _buildSaveButton(),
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
            // Shown if the target is lowered (or an item's price raised)
            // so the selection no longer fits.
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

  Widget _buildSaveButton() {
    final label = _isEditing ? 'Update Order Plan' : 'Save Order Plan';
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _saving ? null : _savePlan,
            icon: const Icon(Icons.save),
            label: Text(_saving ? 'Saving...' : label),
          ),
        ),
      ),
    );
  }
}