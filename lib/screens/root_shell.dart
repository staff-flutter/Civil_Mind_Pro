import 'package:civil_mind_pro/screens/user_page.dart';
import 'package:flutter/material.dart';
import '../boq/boq_state.dart';
import '../theme/app_theme.dart';
import '../app_state.dart';
import 'dashboard_screen.dart';
import 'rate_master_screen.dart';

import 'sop_page.dart';

class RootShell extends StatefulWidget {
  final AppState appState;
  final BoqState boqState;
  const RootShell({super.key, required this.appState, required this.boqState});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
       DashboardScreen(boqState: widget.boqState, appState: widget.appState,),
       RateMasterScreen(appState:widget.appState,),
      UsersPage(appState: widget.appState),
      SopPage(appState: widget.appState),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.tealSoft,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard, color: AppColors.teal), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.currency_rupee_outlined), selectedIcon: Icon(Icons.currency_rupee, color: AppColors.teal), label: 'Rate master'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people, color: AppColors.teal), label: 'Users'),
          NavigationDestination(icon: Icon(Icons.checklist_outlined), selectedIcon: Icon(Icons.checklist, color: AppColors.teal), label: 'SOPs'),
        ],
      ),
    );
  }
}