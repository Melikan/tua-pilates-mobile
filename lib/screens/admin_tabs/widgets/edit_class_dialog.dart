import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';

class EditClassDialog extends StatefulWidget {
  final ClassModel classModel;
  final List<String> branches;

  const EditClassDialog({
    super.key,
    required this.classModel,
    required this.branches,
  });

  @override
  State<EditClassDialog> createState() => _EditClassDialogState();
}

class _EditClassDialogState extends State<EditClassDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _instructorController;
  late TextEditingController _durationController;
  late TextEditingController _capacityController;
  late String _selectedBranch;
  late DateTime _selectedDateTime;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.classModel.title);
    _instructorController =
        TextEditingController(text: widget.classModel.instructorName);
    _durationController =
        TextEditingController(text: widget.classModel.duration.toString());
    _capacityController =
        TextEditingController(text: widget.classModel.capacity.toString());
    _selectedBranch = widget.classModel.branch;
    _selectedDateTime = widget.classModel.classDateTime;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _instructorController.dispose();
    _durationController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final updatedData = {
        'title': _titleController.text.trim(),
        'instructorName': _instructorController.text.trim(),
        'branch': _selectedBranch,
        'duration': int.parse(_durationController.text.trim()),
        'capacity': int.parse(_capacityController.text.trim()),
        'classDateTime': Timestamp.fromDate(_selectedDateTime),
      };
      Navigator.of(context).pop(updatedData);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Dersi Düzenle'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                value: _selectedBranch,
                items: widget.branches
                    .map((label) =>
                        DropdownMenuItem(child: Text(label), value: label))
                    .toList(),
                onChanged: (value) => setState(() => _selectedBranch = value!),
                decoration: const InputDecoration(
                    labelText: 'Şube', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                      labelText: 'Ders Adı', border: OutlineInputBorder()),
                  validator: (v) =>
                      v!.trim().isEmpty ? 'Boş bırakılamaz' : null),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _instructorController,
                  decoration: const InputDecoration(
                      labelText: 'Eğitmen', border: OutlineInputBorder()),
                  validator: (v) =>
                      v!.trim().isEmpty ? 'Boş bırakılamaz' : null),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                    side: BorderSide(color: Colors.grey.shade400)),
                title: Text(
                    DateFormat('dd.MM.yyyy HH:mm').format(_selectedDateTime)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDateTime,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100));
                  if (date == null || !mounted) return;
                  final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(_selectedDateTime));
                  if (time == null) return;
                  setState(() {
                    _selectedDateTime = DateTime(date.year, date.month,
                        date.day, time.hour, time.minute);
                  });
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                        controller: _durationController,
                        decoration: const InputDecoration(
                            labelText: 'Süre (dk)',
                            border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        validator: (v) =>
                            v!.trim().isEmpty ? 'Boş olamaz' : null),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                        controller: _capacityController,
                        decoration: const InputDecoration(
                            labelText: 'Kapasite',
                            border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        validator: (v) =>
                            v!.trim().isEmpty ? 'Boş olamaz' : null),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal')),
        ElevatedButton(onPressed: _submit, child: const Text('Kaydet')),
      ],
    );
  }
}
