import 'package:flutter/material.dart';
import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/screens/home/screen_home.dart';
import 'package:memlog/src/screens/settings/screen_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initialize();
  runApp(const Memlog());
}

/// Entry point.
class Memlog extends StatelessWidget {
  /// Creates a new [Memlog].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'memlog',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.green)),
      home: const DefaultTabController(
        length: 2,
        child: Scaffold(
          bottomNavigationBar: TabBar(
            tabs: [
              Tab(text: 'Entries', icon: Icon(Icons.schedule)),
              Tab(text: 'Settings', icon: Icon(Icons.settings)),
            ],
          ),
          body: TabBarView(children: [ScreenHome(), ScreenSettings()]),
        ),
      ),
    );
  }
}
