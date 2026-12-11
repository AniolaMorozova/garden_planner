import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/app_dependencies.dart';
import '../../core/widgets/feature_snackbar.dart';
import '../calendar/screens/calendar_screen.dart';
import '../garden/bloc/garden_bloc.dart';
import '../home/screens/home_screen.dart';
import '../plants/screens/plants_screen.dart';
import '../plots/screens/plots_screen.dart';

/// оболонка з нижньою панеллю навігації на 4 розділи
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // ефемерний стан: яка вкладка вибрана (setState, а не BLoC)
  int _currentIndex = 0;

  // назви вкладок для screen_view в аналітиці
  static const List<String> _screenNames = ['home', 'plots', 'plants', 'calendar'];

  void _onTabSelected(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    // вкладки не є окремими маршрутами, тому логуємо перегляд вручну
    context.analytics.logScreen(_screenNames[index]);
  }

  @override
  Widget build(BuildContext context) {
    // BlocListener — одноразова дія: показати помилку збереження даних
    return BlocListener<GardenBloc, GardenState>(
      listenWhen: (previous, current) => current.errorMessage != null,
      listener: (context, state) =>
          showAppSnackBar(context, state.errorMessage!, isError: true),
      child: Scaffold(
        // IndexedStack зберігає стан усіх вкладок, показуючи лише вибрану
        body: IndexedStack(
          index: _currentIndex,
          children: [
            HomeScreen(onOpenCalendar: () => _onTabSelected(3)),
            const PlotsScreen(),
            const PlantsScreen(),
            const CalendarScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          destinations: const [
            // icon — коли вкладка не вибрана, selectedIcon — коли вибрана
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Головна',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_on_outlined),
              selectedIcon: Icon(Icons.grid_on),
              label: 'Ділянки',
            ),
            NavigationDestination(
              icon: Icon(Icons.eco_outlined),
              selectedIcon: Icon(Icons.eco),
              label: 'Рослини',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_today),
              label: 'Календар',
            ),
          ],
        ),
      ),
    );
  }
}
