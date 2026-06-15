import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/class_type_model.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';
import 'package:tua_pilates_mobil/services/class_service.dart';

class EgitmenDersOlusturTab extends StatefulWidget {
  final UserModel instructor;
  final VoidCallback onClassCreated;
  const EgitmenDersOlusturTab(
      {super.key, required this.instructor, required this.onClassCreated});

  @override
  State<EgitmenDersOlusturTab> createState() => _EgitmenDersOlusturTabState();
}

class _EgitmenDersOlusturTabState extends State<EgitmenDersOlusturTab> {
  final AdminService _adminService = AdminService();
  final ClassService _classService = ClassService();
  final _formKey = GlobalKey<FormState>();
  final _autoFormKey = GlobalKey<FormState>();

  // Manuel alanlar
  String? _selectedClassTypeId;
  DateTime? _selectedDateTime;
  final _durationController = TextEditingController(text: '50');
  final _capacityController = TextEditingController();
  String _selectedBranch = 'Konyaaltı';
  bool _isLoading = false;

  // Otomatik oluşturucu alanlar
  String _autoBranch = 'Konyaaltı';
  DateTime? _autoStartDate;
  DateTime? _autoEndDate;
  final _autoTimesController = TextEditingController(
      text:
          '10:00, 11:00, 12:30, 14:00, 15:00, 16:00, 17:00, 18:00, 19:00, 20:00'); // ✅ default saatler
  final Set<int> _selectedDays = {};
  final Set<String> _selectedClassTypeIds = {};
  bool _isGenerating = false;

  late Future<List<ClassTypeModel>> _classTypesFuture;

  @override
  void initState() {
    super.initState();
    _classTypesFuture = _adminService.getClassTypes();
  }

  @override
  void dispose() {
    _durationController.dispose();
    _capacityController.dispose();
    _autoTimesController.dispose(); // ✅ eklendi
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _handleCreateClass(List<ClassTypeModel> classTypes) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDateTime == null) {
      _showSnackBar('Lütfen bir tarih ve saat seçin.');
      return;
    }

    final selectedClassType =
        classTypes.firstWhere((ct) => ct.id == _selectedClassTypeId);

    setState(() => _isLoading = true);
    try {
      final newClassData = {
        'title': selectedClassType.name,
        'instructorId': widget.instructor.id,
        'instructorName': widget.instructor.fullName,
        'classDateTime': Timestamp.fromDate(_selectedDateTime!),
        'duration': int.parse(_durationController.text),
        'capacity': int.tryParse(_capacityController.text.trim()) ??
            selectedClassType.defaultCapacity,
        'attendees': [],
        'branch': _selectedBranch,
        'classStatus': 'active'
      };
      await _classService.createClass(newClassData);
      widget.onClassCreated();
      _showSnackBar('Ders başarıyla oluşturuldu.', isError: false);
      _formKey.currentState?.reset();
      setState(() {
        _selectedDateTime = null;
        _selectedClassTypeId = null;
        _capacityController.clear();
        _durationController.text = '50';
      });
    } catch (e) {
      _showSnackBar(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAutoGenerate(List<ClassTypeModel> classTypes) async {
    if (!_autoFormKey.currentState!.validate()) return;
    if (_autoStartDate == null || _autoEndDate == null) {
      _showSnackBar('Başlangıç ve bitiş tarihi seçin.');
      return;
    }
    if (_selectedDays.isEmpty) {
      _showSnackBar('En az bir gün seçin.');
      return;
    }
    if (_selectedClassTypeIds.isEmpty) {
      _showSnackBar('En az bir ders tipi seçin.');
      return;
    }

    final times = _autoTimesController.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    if (times.isEmpty) {
      _showSnackBar('Saat girin (örn: 09:00, 18:30)');
      return;
    }

    setState(() => _isGenerating = true);
    try {
      for (var date = _autoStartDate!;
          date.isBefore(_autoEndDate!.add(const Duration(days: 1)));
          date = date.add(const Duration(days: 1))) {
        if (!_selectedDays.contains(date.weekday)) continue;

        for (final time in times) {
          final parts = time.split(':');
          if (parts.length != 2) continue;
          final hour = int.tryParse(parts[0]);
          final minute = int.tryParse(parts[1]);
          if (hour == null || minute == null) continue;

          final dateTime =
              DateTime(date.year, date.month, date.day, hour, minute);

          for (final typeId in _selectedClassTypeIds) {
            final selectedType = classTypes.firstWhere((ct) => ct.id == typeId);
            final newClassData = {
              'title': selectedType.name,
              'instructorId': widget.instructor.id,
              'instructorName': widget.instructor.fullName,
              'classDateTime': Timestamp.fromDate(dateTime),
              'duration': 50,
              'capacity': selectedType.defaultCapacity,
              'attendees': [],
              'branch': _autoBranch,
              'classStatus': 'active'
            };
            await _classService.createClass(newClassData);
          }
        }
      }

      widget.onClassCreated();
      _showSnackBar('Dersler başarıyla oluşturuldu.', isError: false);
      _autoFormKey.currentState?.reset();
      setState(() {
        _autoStartDate = null;
        _autoEndDate = null;
        _autoTimesController.text =
            '10:00, 11:00, 12:30, 14:00, 15:00, 16:00, 17:00, 18:00, 19:00, 20:00';
        _selectedDays.clear();
        _selectedClassTypeIds.clear();
      });
    } catch (e) {
      _showSnackBar(e.toString());
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ClassTypeModel>>(
      future: _classTypesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
              child: Text('Ders tipleri yüklenemedi: ${snapshot.error}'));
        }

        final classTypes = snapshot.data!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              /// Tek ders oluşturma
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Yeni Ders Oluştur',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 16),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.person, color: Colors.grey),
                          title: const Text("Eğitmen"),
                          subtitle: Text(widget.instructor.fullName,
                              style: Theme.of(context).textTheme.titleMedium),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _selectedBranch,
                          items: ['Konyaaltı', 'Kültür']
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedBranch = val!),
                          decoration: const InputDecoration(
                              labelText: 'Şube', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          validator: (v) =>
                              v == null ? 'Lütfen ders tipi seçin' : null,
                          value: _selectedClassTypeId,
                          items: classTypes
                              .map((ct) => DropdownMenuItem(
                                  value: ct.id, child: Text(ct.name)))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedClassTypeId = val),
                          decoration: const InputDecoration(
                              labelText: 'Ders Tipi',
                              border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                            controller: _durationController,
                            decoration: const InputDecoration(
                                labelText: 'Süre (dk)',
                                border: OutlineInputBorder()),
                            keyboardType: TextInputType.number,
                            validator: (v) =>
                                v!.trim().isEmpty ? 'Boş olamaz' : null),
                        const SizedBox(height: 12),
                        TextFormField(
                            controller: _capacityController,
                            decoration: const InputDecoration(
                                labelText: 'Kapasite',
                                hintText: 'Varsayılan için boş bırakın',
                                border: OutlineInputBorder()),
                            validator: (value) {
                              if (value != null &&
                                  value.isNotEmpty &&
                                  int.tryParse(value) == null) {
                                return 'Lütfen geçerli bir sayı girin.';
                              }
                              return null;
                            },
                            keyboardType: TextInputType.number),
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 12.0),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                              side: BorderSide(color: Colors.grey.shade600)),
                          title: Text(_selectedDateTime == null
                              ? 'Tarih ve Saat Seç'
                              : DateFormat('dd.MM.yyyy HH:mm')
                                  .format(_selectedDateTime!)),
                          trailing: const Icon(Icons.calendar_today),
                          onTap: () async {
                            final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    _selectedDateTime ?? DateTime.now(),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 90)));
                            if (date == null || !mounted) return;
                            final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(
                                    _selectedDateTime ?? DateTime.now()));
                            if (time == null) return;
                            setState(() => _selectedDateTime = DateTime(
                                date.year,
                                date.month,
                                date.day,
                                time.hour,
                                time.minute));
                          },
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16)),
                          onPressed: _isLoading
                              ? null
                              : () => _handleCreateClass(classTypes),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                      color: Colors.white))
                              : const Text('Dersi Oluştur'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              /// Otomatik ders oluşturma
              Card(
                color: Colors.grey.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _autoFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Otomatik Ders Oluştur',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _autoBranch,
                          items: ['Konyaaltı', 'Kültür']
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _autoBranch = val!),
                          decoration: const InputDecoration(
                              labelText: 'Şube', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ListTile(
                                shape: RoundedRectangleBorder(
                                    side:
                                        BorderSide(color: Colors.grey.shade400),
                                    borderRadius: BorderRadius.circular(4)),
                                title: Text(_autoStartDate == null
                                    ? 'Başlangıç Tarihi'
                                    : DateFormat('dd.MM.yyyy')
                                        .format(_autoStartDate!)),
                                trailing: const Icon(Icons.calendar_today),
                                onTap: () async {
                                  final date = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 180)));
                                  if (date != null) {
                                    setState(() => _autoStartDate = date);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ListTile(
                                shape: RoundedRectangleBorder(
                                    side:
                                        BorderSide(color: Colors.grey.shade400),
                                    borderRadius: BorderRadius.circular(4)),
                                title: Text(_autoEndDate == null
                                    ? 'Bitiş Tarihi'
                                    : DateFormat('dd.MM.yyyy')
                                        .format(_autoEndDate!)),
                                trailing: const Icon(Icons.calendar_today),
                                onTap: () async {
                                  final date = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 180)));
                                  if (date != null) {
                                    setState(() => _autoEndDate = date);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _autoTimesController,
                          decoration: const InputDecoration(
                              labelText: 'Saatler',
                              hintText: 'Örn: 09:00, 18:00',
                              border: OutlineInputBorder()),
                          validator: (v) =>
                              v!.trim().isEmpty ? 'En az bir saat girin' : null,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: List.generate(7, (index) {
                            final dayName = [
                              'Pzt',
                              'Sal',
                              'Çar',
                              'Per',
                              'Cum',
                              'Cmt',
                              'Paz'
                            ][index];
                            final dayValue = index + 1;
                            final isSelected = _selectedDays.contains(dayValue);
                            return FilterChip(
                              label: Text(dayName),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedDays.add(dayValue);
                                  } else {
                                    _selectedDays.remove(dayValue);
                                  }
                                });
                              },
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: classTypes.map((ct) {
                            final isSelected =
                                _selectedClassTypeIds.contains(ct.id);
                            return FilterChip(
                              label: Text(ct.name),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedClassTypeIds.add(ct.id);
                                  } else {
                                    _selectedClassTypeIds.remove(ct.id);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16)),
                          icon: _isGenerating
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.auto_awesome),
                          label: Text(_isGenerating
                              ? 'Oluşturuluyor...'
                              : 'Dersleri Otomatik Oluştur'),
                          onPressed: _isGenerating
                              ? null
                              : () => _handleAutoGenerate(classTypes),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }
}
