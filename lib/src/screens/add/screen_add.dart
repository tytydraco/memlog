import 'package:flutter/material.dart';
import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/model/model_entry.dart';

/// Screen for adding a new entry.
class ScreenAdd extends StatefulWidget {
  /// Creates a new [ScreenAdd].
  const new({this.entry, super.key});

  /// The starting [ModelEntry].
  final ModelEntry? entry;

  @override
  State<ScreenAdd> createState() => _ScreenAddState();
}

class _ScreenAddState extends State<ScreenAdd> {
  late DateTime _timestamp = widget.entry != null
      ? DateTime.fromMillisecondsSinceEpoch(
          widget.entry!.millisecondsSinceEpoch,
        )
      : DateTime.now();
  late final _controller = TextEditingController(
    text: widget.entry?.dosage.toString(),
  );
  final _formKey = GlobalKey<FormState>();
  late bool _isAlkalineUrine =
      widget.entry != null && widget.entry!.isAlkalineUrine;

  Future<void> _pickTimestamp() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _timestamp,
      firstDate: DateTime(0000),
      lastDate: DateTime(9999),
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_timestamp),
    );
    if (pickedTime == null) return;

    final pickedTimestamp = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() => _timestamp = pickedTimestamp);
  }

  Future<void> _save() async {
    if (_formKey.currentState == null) return;
    final validated = _formKey.currentState!.validate();
    if (!validated) return;

    final dosage = double.parse(_controller.text);
    final entry = ModelEntry(
      millisecondsSinceEpoch: _timestamp.millisecondsSinceEpoch,
      isAlkalineUrine: _isAlkalineUrine,
      dosage: dosage,
    );

    if (widget.entry != null) {
      await deleteEntry(
        millisecondsSinceEpoch: widget.entry!.millisecondsSinceEpoch,
      );
    }

    await addEntry(entry);

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add')),
      floatingActionButton: FloatingActionButton(
        onPressed: _save,
        child: const Icon(Icons.save),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Timestamp'),
              subtitle: Text(_timestamp.toString()),
              onTap: _pickTimestamp,
            ),
            const Divider(),

            ListTile(
              leading: const Icon(Icons.numbers),
              title: const Text('Dosage'),
              subtitle: SizedBox(
                width: 40,
                child: TextFormField(
                  validator: (content) {
                    if (content == null || content.isEmpty) {
                      return 'Must not be empty.';
                    }

                    final dosage = double.tryParse(content);
                    if (dosage == null) {
                      return 'Invalid dosage.';
                    }

                    return null;
                  },
                  controller: _controller,
                  decoration: const InputDecoration(
                    hint: Text('10mg'),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const Divider(),

            ListTile(
              leading: const Icon(Icons.local_drink),
              title: const Text('Alkaline urine pH'),
              trailing: Checkbox(
                value: _isAlkalineUrine,
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _isAlkalineUrine = value);
                },
              ),
            ),
            const Divider(),
          ],
        ),
      ),
    );
  }
}
