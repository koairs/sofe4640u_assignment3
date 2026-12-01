import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import 'plan_order_screen.dart';

/// Lets the user look up the order plan for a date, lists every saved
/// plan with the newest date first, and allows editing or deleting plans.
class SavedPlansScreen extends StatefulWidget {
  const SavedPlansScreen({super.key});

  @override
  State<SavedPlansScreen> createState() => _SavedPlansScreenState();
}

class _SavedPlansScreenState extends State<SavedPlansScreen> {
  final _db = DatabaseHelper.instance;

  List<OrderPlan> _plans = [];
  Map<int, FoodItem> _itemsById = {};
  bool _loading = true;

  DateTime? _queryDate;
  OrderPlan? _queryResult;

  @override
  void initState() {
    super.initState();
    debugPrint('SavedPlans initState');
    // Reload when plans change, and when menu items change
    // (names/prices shown in each plan come from the menu).
    _db.plansChanged.addListener(_loadData);
    _db.foodItemsChanged.addListener(_loadData);
    _loadData();
  }

  @override
  void dispose() {
    _db.plansChanged.removeListener(_loadData);
    _db.foodItemsChanged.removeListener(_loadData);
    super.dispose();
  }

  /// Loads all plans, plus the food items so ids can be shown as names.
  /// Also re-runs the date query so its result stays up to date.
  Future<void> _loadData() async {
    final plans = await _db.getAllOrderPlans();
    final items = await _db.getAllFoodItems();
    OrderPlan? queryResult;
    if (_queryDate != null) {
      queryResult = await _db.getOrderPlanByDate(formatDate(_queryDate!));
    }
    if (!mounted) return;
    setState(() {
      _plans = plans;
      _itemsById = {for (final item in items) item.id!: item};
      _queryResult = queryResult;
      _loading = false;
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickQueryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _queryDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;

    final result = await _db.getOrderPlanByDate(formatDate(picked));
    debugPrint('query ${formatDate(picked)}: ${result == null ? 'none' : 'found'}');
    if (!mounted) return;
    setState(() {
      _queryDate = picked;
      _queryResult = result;
    });
  }

  void _clearQuery() {
    setState(() {
      _queryDate = null;
      _queryResult = null;
    });
  }

  /// Opens the planner in edit mode for this plan.
  Future<void> _editPlan(OrderPlan plan) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PlanOrderScreen(editingPlan: plan)),
    );
    // The list reloads by itself through plansChanged.
    if (saved == true && mounted) _showMessage('Order plan updated');
  }

  Future<void> _deletePlan(OrderPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete plan?'),
        content: Text('The order plan for ${plan.date} will be removed.'),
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
    if (confirmed != true) return;
    await _db.deleteOrderPlan(plan.id!);
    debugPrint('deleted plan ${plan.date}');
    if (mounted) _showMessage('Plan for ${plan.date} deleted');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Plans')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(8),
          children: [
            _buildQuerySection(),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'All plans (newest first)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.lobsterRed,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_plans.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No plans saved yet. Create one in Plan Order.'),
              ),
            for (final plan in _plans)
              _PlanCard(
                plan: plan,
                itemsById: _itemsById,
                onEdit: () => _editPlan(plan),
                onDelete: () => _deletePlan(plan),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuerySection() {
    final result = _queryResult;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Find a plan by date',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month,
                  color: AppColors.lobsterRed),
              title: Text(
                _queryDate == null ? 'Pick a date' : formatDate(_queryDate!),
              ),
              trailing: _queryDate == null
                  ? const Icon(Icons.search)
                  : IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close),
                onPressed: _clearQuery,
              ),
              onTap: _pickQueryDate,
            ),
            if (_queryDate != null)
              result == null
                  ? Text(
                'No plan found for ${formatDate(_queryDate!)}',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error),
              )
                  : _PlanCard(
                plan: result,
                itemsById: _itemsById,
                initiallyExpanded: true,
                onEdit: () => _editPlan(result),
                onDelete: () => _deletePlan(result),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shows one order plan: date, item count and total, expandable to list
/// each selected item with its cost, plus Edit and Delete buttons.
class _PlanCard extends StatelessWidget {
  final OrderPlan plan;
  final Map<int, FoodItem> itemsById;
  final bool initiallyExpanded;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PlanCard({
    required this.plan,
    required this.itemsById,
    required this.onEdit,
    required this.onDelete,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    // Turn the saved ids back into food items, skipping any that no longer exist.
    final items =
    plan.itemIds.map((id) => itemsById[id]).whereType<FoodItem>().toList();
    final total = items.fold<double>(0, (sum, item) => sum + item.cost);
    // Can happen if an item's price was raised after the plan was saved.
    final overTarget = toCents(total) > toCents(plan.targetCost);
    final errorColor = Theme.of(context).colorScheme.error;

    return Card(
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: const Icon(Icons.receipt_long, color: AppColors.lobsterRed),
        title: Text(
          plan.date,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${items.length} items • ${formatCost(total)} of '
              '${formatCost(plan.targetCost)}',
          style: overTarget ? TextStyle(color: errorColor) : null,
        ),
        children: [
          for (final item in items)
            ListTile(
              dense: true,
              title: Text(item.name),
              trailing: Text(formatCost(item.cost)),
            ),
          if (items.length < plan.itemIds.length)
            const ListTile(
              dense: true,
              title: Text('Some items in this plan were removed from the menu'),
            ),
          if (overTarget)
            ListTile(
              dense: true,
              title: Text(
                'Prices changed: this plan is now over its target. Edit it to fix.',
                style: TextStyle(color: errorColor),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, color: errorColor),
                  label: Text('Delete', style: TextStyle(color: errorColor)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}