import 'package:flutter/material.dart';
import '../state/cycle_count_controller.dart';
import 'cycle_tasks_screen.dart';
import 'settings_screen.dart';
import 'sync_queue_screen.dart';

class HomeShell extends StatefulWidget {
  final CycleCountController controller;

  const HomeShell({
    super.key,
    required this.controller,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final pendingCount = ctrl.pendingSyncRecords.length;

        final pages = [
          CycleTasksScreen(
            controller: ctrl,
            onOpenSettings: () => setState(() => _currentIndex = 2),
          ),
          SyncQueueScreen(controller: ctrl),
          SettingsScreen(controller: ctrl),
        ];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Daily Cycle Count'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(
                    ctrl.isOnline ? Icons.wifi : Icons.wifi_off,
                    size: 16,
                    color: ctrl.isOnline
                        ? Colors.green.shade800
                        : Colors.orange.shade800,
                  ),
                  label: Text(
                    ctrl.isOnline ? 'Online' : 'Offline',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          body: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          floatingActionButton: _currentIndex == 0
              ? FloatingActionButton.extended(
                  onPressed: () => openBarcodeScanner(context, ctrl),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.assignment_outlined),
                selectedIcon: Icon(Icons.assignment),
                label: 'Tugas',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: const Icon(Icons.sync_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: const Icon(Icons.sync),
                ),
                label: 'Riwayat & Sync',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
