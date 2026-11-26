import 'package:flutter/material.dart';
import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/screens/home/screen_home.dart';

void main() {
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
      home: FutureBuilder(
        future: initialize(),
        builder: (context, asyncSnapshot) {
          if (asyncSnapshot.connectionState == ConnectionState.done) {
            return const ScreenHome();
          } else {
            return const CircularProgressIndicator();
          }
        },
      ),
    );
  }
}
