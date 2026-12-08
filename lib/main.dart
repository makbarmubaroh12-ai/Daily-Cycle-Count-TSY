import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'state/cycle_count_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DailyCycleCountApp());
}

class DailyCycleCountApp extends StatefulWidget {
  const DailyCycleCountApp({super.key});

  @override
  State<DailyCycleCountApp> createState() => _DailyCycleCountAppState();
}

class _DailyCycleCountAppState extends State<DailyCycleCountApp> {
  final CycleCountController _controller = CycleCountController();

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Cycle Count',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F766E),
        brightness: Brightness.light,
      ),
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.isInitialized) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return HomeShell(controller: _controller);
        },
      ),
    );
  }
}
