import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'data/app_database.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(await AppDatabase.open());
  await state.refresh();
  runApp(
    ChangeNotifierProvider.value(value: state, child: const KhorochKotoApp()),
  );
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
