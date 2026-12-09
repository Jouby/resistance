import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'services/storage.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final storage = await Storage.open();
  runApp(InfiltresApp(storage: storage));
}

class InfiltresApp extends StatelessWidget {
  const InfiltresApp({super.key, required this.storage});

  final Storage storage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Infiltrés',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeScreen(storage: storage),
    );
  }
}
