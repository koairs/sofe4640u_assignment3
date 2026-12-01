import 'package:material_ui/material_ui.dart';

import 'menu_screen.dart';
import 'plan_order_screen.dart';
import 'saved_plans_screen.dart';

/// Holds the bottom navigation bar and switches between the main screens.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  // IndexedStack keeps each screen alive, so switching tabs
  // doesn't lose what the user typed or selected.
  static const _screens = [
    MenuScreen(),
    PlanOrderScreen(),
    SavedPlansScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() {
            _index = i;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_calendar),
            label: 'Plan Order',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Saved Plans',
          ),
        ],
      ),
    );
  }
}