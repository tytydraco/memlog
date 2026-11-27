import 'dart:async';

import 'package:flutter/material.dart';
import 'package:memlog/src/data/storage.dart';

/// Settings screen.
class ScreenSettings extends StatefulWidget {
  /// Creates a new [ScreenSettings].
  const new({super.key});

  @override
  State<ScreenSettings> createState() => _ScreenSettingsState();
}

class _ScreenSettingsState extends State<ScreenSettings> {
  var _halfLife = 80.0;
  var _alkalineFactor = 80.0;

  Future<void> _loadStoredValues() async {
    _halfLife = await getHalfLife();
    _alkalineFactor = await getAlkalineFactor();
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadStoredValues());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            title: Text('Half life (${_halfLife.round()}h)'),
            subtitle: Slider(
              value: _halfLife,
              max: 200,
              divisions: 200,
              onChanged: (value) async {
                await setHalfLife(value);
                setState(() => _halfLife = value);
              },
            ),
          ),
          const Divider(),

          ListTile(
            title: Text(
              'Alkaline pH clearance reduction '
              '(${_alkalineFactor.round()}%)',
            ),
            subtitle: Slider(
              value: _alkalineFactor,
              max: 100,
              divisions: 100,
              onChanged: (value) async {
                await setAlkalineFactor(value);
                setState(() => _alkalineFactor = value);
              },
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}
