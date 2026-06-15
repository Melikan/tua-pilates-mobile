import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';
import 'package:uuid/uuid.dart';
import 'package:timezone/timezone.dart' as tz;

class AssignPackageDialog extends StatefulWidget {
  final UserModel user;
  final VoidCallback onPackageAssigned;

  const AssignPackageDialog({
    super.key,
    required this.user,
    required this.onPackageAssigned,
  });

  @override
  State<AssignPackageDialog> createState() => _AssignPackageDialogState();
}

class _AssignPackageDialogState extends State<AssignPackageDialog> {
  final AdminService _adminService = AdminService();
  final _formKey = GlobalKey<FormState>();
  final _classesController = TextEditingController(text: '8');
  final _priceController = TextEditingController();
  int _durationWeeks = 4;
  bool _isLoading = false;

  @override
  void dispose() {
    _classesController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor:
          isError ? Theme.of(context).colorScheme.error : Colors.green,
    ));
  }

  Future<void> _handleAssignPackage() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    final location = tz.getLocation('Europe/Istanbul');
    final nowInTurkey = tz.TZDateTime.now(location);
    final expiryDate = nowInTurkey.add(Duration(days: _durationWeeks * 7));
    const uuid = Uuid();

    final newPackage = {
      'id': uuid.v4(),
      'classesAssigned': int.parse(_classesController.text),
      'classesRemaining': int.parse(_classesController.text),
      'assignedAt': Timestamp.fromDate(nowInTurkey),
      'expiryDate': Timestamp.fromDate(expiryDate),
      'price': double.parse(_priceController.text),
      'durationWeeks': _durationWeeks,
    };

    try {
      await _adminService.assignPackage(widget.user.id, newPackage);
      widget.onPackageAssigned();
      if (mounted) Navigator.of(context).pop();
      _showSnackBar('Paket başarıyla eklendi.', isError: false);
    } catch (e) {
      _showSnackBar(e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.user.fullName} - Paket Tanımla'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _classesController,
                decoration: const InputDecoration(labelText: 'Ders Sayısı'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null ||
                      int.tryParse(value) == null ||
                      int.parse(value) <= 0) {
                    return 'Geçerli bir ders sayısı girin.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _priceController,
                decoration:
                    const InputDecoration(labelText: 'Paket Ücreti (TL)'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null ||
                      value.isEmpty ||
                      double.tryParse(value) == null ||
                      double.parse(value) < 0) {
                    return 'Geçerli bir ücret girin.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _durationWeeks,
                decoration: const InputDecoration(labelText: 'Paket Süresi'),
                items: List.generate(12, (index) => index + 1)
                    .map((weeks) => DropdownMenuItem(
                          value: weeks,
                          child: Text('$weeks Hafta'),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _durationWeeks = value);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal')),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleAssignPackage,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 3))
              : const Text('Kaydet'),
        ),
      ],
    );
  }
}
