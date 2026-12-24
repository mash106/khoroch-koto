import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import 'history_page.dart';
import 'home_page.dart';
import 'report_page.dart';
import 'settings_page.dart';
import 'theme.dart';

/// Holds the four pages and the bar at the bottom.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _page = 0;
  late final AppLifecycleListener _lifecycle;
  late final AppState _app = context.read<AppState>();

  @override
  void initState() {
    super.initState();
    // Coming back the next morning should show the new day.
    _lifecycle = AppLifecycleListener(
      onResume: _app.refresh,
    );
    _app.writeRequest.addListener(_openToday);
  }

  /// The reminder was tapped: close anything open and show Today.
  void _openToday() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _page = 0);
  }

  @override
  void dispose() {
    _app.writeRequest.removeListener(_openToday);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: IndexedStack(
        index: _page,
        children: const [
          HomePage(),
          HistoryPage(),
          ReportPage(),
          SettingsPage(),
        ],
      ),
      bottomNavigationBar: typing
          ? null
          : _BottomBar(page: _page, onTap: (i) => setState(() => _page = i)),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int page;
  final ValueChanged<int> onTap;

  const _BottomBar({required this.page, required this.onTap});

  static const _names = ['Today', 'History', 'Report', 'Settings'];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SafeArea(
      top: false,
      child: Row(
        children: [
          for (var i = 0; i < _names.length; i++)
            Expanded(
              child: Semantics(
                selected: page == i,
                button: true,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _names[i],
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight:
                                page == i ? FontWeight.w600 : FontWeight.w400,
                            color: page == i ? c.ink : c.soft,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 18,
                          height: 6,
                          decoration: BoxDecoration(
                            color: page == i ? c.lily : Colors.transparent,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(6),
                              bottomRight: Radius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
