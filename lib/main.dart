import 'package:material_ui/material_ui.dart';

import 'ring/activity.dart';
import 'ring/ring_device.dart';
import 'screens/activity_screen.dart';
import 'screens/home_screen.dart';
import 'screens/me_screen.dart';
import 'theme/tokens.dart';

void main() => runApp(VoltgenApp(ring: MockRingDevice()));

class VoltgenApp extends StatelessWidget {
  const VoltgenApp({super.key, required this.ring, this.now});
  final RingDevice ring;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VOLTGEN',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ja'),
      theme: buildTheme(),
      home: Shell(ring: ring, today: now ?? DateTime.now()),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  static const _tabs = ['ホーム', '睡眠', '運動＆休息', 'マイページ'];
  static const _icons = [
    Icons.circle_outlined,
    Icons.nightlight_outlined,
    Icons.waves,
    Icons.person_outline,
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(ring: widget.ring, today: widget.today),
      _Placeholder(_tabs[1]),
      ActivityScreen(today: widget.today, recent: fixtureWorkouts()),
      MeScreen(ring: widget.ring),
    ];
    return Scaffold(
      body: AnimatedSwitcher(
        duration: Tk.tabFade,
        child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xF0FFFFFF),
          border: Border(top: BorderSide(color: Tk.line, width: .5)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: i == _tab,
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _tab = i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_icons[i],
                                size: 24,
                                color: i == _tab ? Tk.ink : Tk.grey2),
                            const SizedBox(height: 4),
                            Text(_tabs[i],
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: i == _tab
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: i == _tab ? Tk.ink : Tk.grey2)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => Center(
      child: Text(name, style: const TextStyle(color: Tk.grey2)));
}
