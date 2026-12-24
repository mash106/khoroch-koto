import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'data/app_database.dart';
import 'reminder.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final reminder = Reminder();
  final state = AppState(await AppDatabase.open(), reminder);
  await reminder.start(state.openedFromReminder);
  await state.refresh();
  runApp(
    ChangeNotifierProvider.value(value: state, child: const KhorochKotoApp()),
  );

  // These need the first page to be on the screen.
  await WidgetsBinding.instance.endOfFrame;
  await reminder.checkLaunch();
  await state.askReminderOnce();
}

class KhorochKotoApp extends StatelessWidget {
  const KhorochKotoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Khoroch Koto',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Palette.day, Brightness.light),
      darkTheme: buildTheme(Palette.night, Brightness.dark),
      home: const Shell(),
    );
  }
}
