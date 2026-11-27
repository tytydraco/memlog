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
    var selectedDateTime = DateTime.now();
    var isSubmitted = false;
    String? errorText;

    String formatDateTime(DateTime dt) {
      final month = dt.month.toString().padLeft(2, '0');
      final day = dt.day.toString().padLeft(2, '0');
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.year}-$month-$day $hour:$minute';
    }

    try {
      final entry = await showDialog<ModelEntry>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> pickDateTime() async {
                final pickedDate = await showDatePicker(
                  context: context,
                  initialDate: selectedDateTime,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (pickedDate == null || !context.mounted) return;

                final pickedTime = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(selectedDateTime),
                );
                if (pickedTime == null) return;

                setDialogState(() {
                  selectedDateTime = DateTime(
                    pickedDate.year,
                    pickedDate.month,
                    pickedDate.day,
                    pickedTime.hour,
                    pickedTime.minute,
                  );
                });
              }

              void submit() {
                if (isSubmitted) return;

                final normalized = controller.text.trim().replaceAll(',', '.');
                final parsed = double.tryParse(normalized);

                if (parsed == null || parsed <= 0) {
                  setDialogState(() {
                    errorText = 'Enter a valid positive number';
                  });
                  return;
                }

                isSubmitted = true;
                Navigator.pop(
                  dialogContext,
                  ModelEntry(
                    dosage: parsed,
                    isAlkalineUrine: isAlkalineUrine,
                    millisecondsSinceEpoch:
                        selectedDateTime.millisecondsSinceEpoch,
                  ),
                );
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
                      textInputAction: TextInputAction.done,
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
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.schedule),
                      title: const Text('Timestamp'),
                      subtitle: Text(formatDateTime(selectedDateTime)),
                      onTap: pickDateTime,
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
                    onPressed: () {
                      if (isSubmitted) return;
                      isSubmitted = true;
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Cancel'),
                  ),
                  TextButton(onPressed: submit, child: const Text('Add')),
                ],
              );
            },
          );
        },
      );

      if (entry == null || !mounted) return;

      await addEntry(entry);
      if (!mounted) return;

      setState(() {});
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
      });
    }
  }

  double _calculateCurrentLevel() {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    const baseHalfLifeMs = 80 * 60 * 60 * 1000.0;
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
      appBar: AppBar(
        title: Text(titleText),
        actions: [
          IconButton(
            onPressed: () async {
              await clipboardExport();
              setState(() {});

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Exported to clipboard.')),
                );
              }
            },
            icon: const Icon(Icons.upload),
          ),
          IconButton(
            onPressed: () async {
              final success = await clipboardImport();

              if (!success) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to import from clipboard.'),
                    ),
                  );
                }
                return;
              }

              setState(() {});

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Imported from clipboard.')),
                );
              }
            },
            icon: const Icon(Icons.download),
          ),
        ],
      ),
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
