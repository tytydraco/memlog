import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/model/model_entry.dart';

/// Home screen page.
class ScreenHome extends StatefulWidget {
  /// Creates a new [ScreenHome].
  const new({super.key});

  @override
  State<ScreenHome> createState() => _ScreenHomeState();
}

class _ScreenHomeState extends State<ScreenHome> {
  Widget _buildEntryWidget(ModelEntry entry) {
    var subtitleText = '${entry.dosage}mg';
    if (entry.isAlkalineUrine) subtitleText += ', alkaline';

    final timestamp = DateTime.fromMillisecondsSinceEpoch(
      entry.millisecondsSinceEpoch,
    );
    return ListTile(
      title: Text(timestamp.toString()),
      subtitle: Text(subtitleText),

      trailing: IconButton(
        onPressed: () async {
          await deleteEntry(
            millisecondsSinceEpoch: entry.millisecondsSinceEpoch,
          );
          setState(() {});
        },
        icon: const Icon(Icons.delete),
      ),
    );
  }

  Future<void> _addNewEntry() async {
    final controller = TextEditingController();
    var isAlkalineUrine = false;
    String? errorText;

    try {
      final result = await showDialog<(double dosage, bool isAlkalineUrine)>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              void submit() {
                final normalized = controller.text.trim().replaceAll(',', '.');
                final parsed = double.tryParse(normalized);

                if (parsed == null || parsed <= 0) {
                  setDialogState(() {
                    errorText = 'Enter a valid positive number';
                  });
                  return;
                }

                Navigator.pop(dialogContext, (parsed, isAlkalineUrine));
              }

              return AlertDialog(
                title: const Text('Add entry'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: '10mg',
                        errorText: errorText,
                      ),
                      onChanged: (_) {
                        if (errorText != null) {
                          setDialogState(() => errorText = null);
                        }
                      },
                      onSubmitted: (_) => submit(),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Alkaline urine'),
                      value: isAlkalineUrine,
                      onChanged: (value) {
                        setDialogState(() {
                          isAlkalineUrine = value ?? false;
                        });
                      },
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  TextButton(onPressed: submit, child: const Text('Add')),
                ],
              );
            },
          );
        },
      );

      if (result == null || !mounted) return;

      final (dosage, alkalineUrine) = result;
      await addEntry(isAlkalineUrine: alkalineUrine, dosage: dosage);
      if (!mounted) return;

      setState(() {});
    } finally {
      controller.dispose();
    }
  }

  double _calculateCurrentLevel() {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    const baseHalfLifeMs = 40 * 60 * 60 * 1000.0;
    const alkalineMultiplier = 0.2; // 80% clearance reduction -> 20% clearance

    var total = 0.0;

    for (final entry in entries) {
      final elapsedMs = nowMs - entry.millisecondsSinceEpoch;
      if (elapsedMs < 0) continue;

      final effectiveHalfLifeMs = entry.isAlkalineUrine
          ? baseHalfLifeMs / alkalineMultiplier
          : baseHalfLifeMs;

      final halfLivesElapsed = elapsedMs / effectiveHalfLifeMs;
      total += entry.dosage * math.pow(0.5, halfLivesElapsed);
    }

    return total;
  }

  @override
  Widget build(BuildContext context) {
    final currentBloodLevel = _calculateCurrentLevel().round();
    final titleText = '${currentBloodLevel}mg';

    return Scaffold(
      appBar: AppBar(title: Text(titleText)),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 12,
        children: [
          FloatingActionButton(
            onPressed: () async => await _addNewEntry(),
            child: const Icon(Icons.add),
          ),
        ],
      ),
      body: ListView.separated(
        itemBuilder: (context, index) {
          final entry = entries[index];
          return _buildEntryWidget(entry);
        },
        separatorBuilder: (_, _) => const Divider(),
        itemCount: entries.length,
      ),
    );
  }
}
