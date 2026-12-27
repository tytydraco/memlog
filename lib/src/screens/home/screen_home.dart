import 'package:flutter/material.dart';
import 'package:memlog/src/data/home_widget.dart';
import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/model/model_entry.dart';
import 'package:memlog/src/screens/add/screen_add.dart';
import 'package:memlog/src/screens/chart/screen_chart.dart';
import 'package:memlog/src/screens/home/blood_level_card.dart';
import 'package:memlog/src/screens/settings/screen_settings.dart';
import 'package:memlog/src/util/blood_level_curve.dart';
import 'package:memlog/src/util/calculate_blood_level.dart';
import 'package:memlog/src/util/dialog_confirm.dart';

/// Home screen page.
class ScreenHome extends StatefulWidget {
  /// Creates a new [ScreenHome].
  const new({super.key});

  @override
  State<ScreenHome> createState() => _ScreenHomeState();
}

class _ScreenHomeState extends State<ScreenHome> {
  Future<void> _clipboardExport() async {
    await clipboardExport();
    setState(() {});

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Exported to clipboard.')));
    }
  }

  Future<void> _clipboardImport() async {
    final confirm = await dialogConfirm(
      context,
      message: 'This will replace all existing entries.',
    );
    if (!confirm) return;

    final success = await clipboardImport();

    if (!success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to import from clipboard.')),
        );
      }
      return;
    }

    setState(() {});

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Imported from clipboard.')));
    }
  }

  Future<void> _deleteAllEntries() async {
    final confirm = await dialogConfirm(
      context,
      message: 'This will delete all entries.',
    );
    if (!confirm) return;

    await deleteAllEntries();

    setState(() {});

    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Deleted all entries.')));
    }
  }

  Widget _buildEntryWidget(ModelEntry entry) {
    var subtitleText = '${entry.dosage}mg';
    if (entry.isAlkalineUrine) subtitleText += ', alkaline';

    final timestamp = DateTime.fromMillisecondsSinceEpoch(
      entry.millisecondsSinceEpoch,
    );
    return ListTile(
      title: Text(timestamp.toString()),
      subtitle: Text(subtitleText),
      onTap: () async => await _openAdd(entry: entry),
      trailing: IconButton(
        onPressed: () async {
          final confirm = await dialogConfirm(
            context,
            message: 'This entry will be deleted.',
          );
          if (!confirm) return;

          await deleteEntry(
            millisecondsSinceEpoch: entry.millisecondsSinceEpoch,
          );
          setState(() {});
        },
        icon: const Icon(Icons.delete),
      ),
    );
  }

  Future<void> _openAdd({ModelEntry? entry}) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => ScreenAdd(entry: entry)),
    );
    setState(() {});
  }

  Future<void> _openChart(BloodLevelCurve curve) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => ScreenChart(curve: curve)),
    );
    setState(() {});
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const ScreenSettings()),
    );
    await updateHomeWidget();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: loadBloodLevelCurve(),
      builder: (context, asyncSnapshot) {
        if (asyncSnapshot.connectionState != ConnectionState.done) {
          return const CircularProgressIndicator();
        }

        final curve = asyncSnapshot.data!;
        final level = curve.levelAt(DateTime.now().millisecondsSinceEpoch);
        final titleText = '${level.round()}mg';

        return Scaffold(
          appBar: AppBar(
            title: Text(titleText),
            actions: [
              IconButton(
                onPressed: _clipboardExport,
                icon: const Icon(Icons.upload),
              ),
              IconButton(
                onPressed: _clipboardImport,
                icon: const Icon(Icons.download),
              ),
              IconButton(
                onPressed: _deleteAllEntries,
                icon: const Icon(Icons.delete_sweep),
              ),
              IconButton(
                onPressed: _openSettings,
                icon: const Icon(Icons.settings),
              ),
            ],
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 12,
            children: [
              FloatingActionButton(
                onPressed: _openAdd,
                child: const Icon(Icons.add),
              ),
            ],
          ),
          body: ListView.separated(
            itemBuilder: (context, index) => index == 0
                ? BloodLevelCard(
                    curve: curve,
                    onTap: () async => await _openChart(curve),
                  )
                : _buildEntryWidget(entries[index - 1]),
            separatorBuilder: (_, index) =>
                index == 0 ? const SizedBox.shrink() : const Divider(),
            itemCount: entries.isEmpty ? 0 : entries.length + 1,
          ),
        );
      },
    );
  }
}
