import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../theme.dart';
import '../utils/formatters.dart';

/// Shows every food item stored in the database with its cost.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<List<FoodItem>> _foodItemsFuture;

  @override
  void initState() {
    super.initState();
    _foodItemsFuture = DatabaseHelper.instance.getAllFoodItems();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Red Lobster Orders')),
      body: FutureBuilder<List<FoodItem>>(
        future: _foodItemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Could not load menu: ${snapshot.error}'));
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('No menu items yet.'));
          }
          return Column(
            children: [
              _MenuHeader(itemCount: items.length),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      leading: const Icon(Icons.restaurant_menu,
                          color: AppColors.lobsterRed),
                      title: Text(item.name),
                      trailing: Text(
                        formatCost(item.cost),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepNavy,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Banner at the top of the menu with the logo and item count.
class _MenuHeader extends StatelessWidget {
  final int itemCount;

  const _MenuHeader({required this.itemCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const AppLogo(size: 56),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Our Menu',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.lobsterRed,
                      fontWeight: FontWeight.bold)),
              Text('$itemCount items'),
            ],
          ),
        ],
      ),
    );
  }
}