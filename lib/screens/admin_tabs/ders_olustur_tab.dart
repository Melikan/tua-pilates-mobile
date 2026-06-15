import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/class_type_model.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';
import 'package:tua_pilates_mobil/services/class_service.dart';
import 'package:timezone/timezone.dart' as tz;

class DersOlusturTab extends StatefulWidget {
  final VoidCallback onClassCreated;

  const DersOlusturTab({super.key, required this.onClassCreated});

  @override
  State<DersOlusturTab> createState() => _DersOlusturTabState();
}

class _DersOlusturTabState extends State<DersOlusturTab> {
  final AdminService _adminService = AdminService();
  final ClassService _classService = ClassService();

  // Manuel Form State
  final _manualFormKey = GlobalKey<FormState>();
  String? _manualClassTypeId;
  String? _manualInstructorId;
  DateTime? _manualClassDateTime;
  final _manualDurationController = TextEditingController(text: '50');
  final _manualCapacityController = TextEditingController();
  String _manualBranch = 'Konyaaltı';
  bool _isCreatingManual = false;

  // Otomatik Form State
  final _autoFormKey = GlobalKey<FormState>();
  String _autoBranch = 'Konyaaltı';
  String? _autoInstructorId;
  DateTime? _autoStartDate;
  DateTime? _autoEndDate;
  final _autoTimesController = TextEditingController(
      text:
          '10:00, 11:00, 12:30, 14:00, 15:00, 16:00, 17:00, 18:00, 19:00, 20:00');
  final Set<int> _selectedDays = {}; // 1:Pzt, ..., 7:Paz
  final Set<String> _selectedClassTypeIds = {};
  bool _isGenerating = false;

  late Future<Map<String, dynamic>> _initialDataFuture;

  @override
  void initState() {
    super.initState();
    _initialDataFuture = _loadInitialData();
  }

  @override
  void dispose() {
    _manualDurationController.dispose();
    _manualCapacityController.dispose();
    _autoTimesController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadInitialData() async {
    final instructors = await _adminService.getInstructors();
    final classTypes = await _adminService.getClassTypes();
    return {'instructors': instructors, 'classTypes': classTypes};
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _handleManualCreateClass(
      List<ClassTypeModel> classTypes, List<UserModel> instructors) async {
    if (!_manualFormKey.currentState!.validate()) return;
    if (_manualClassDateTime == null) {
      _showSnackBar('Lütfen bir tarih ve saat seçin.');
      return;
    }

    final selectedClassType =
        classTypes.firstWhere((ct) => ct.id == _manualClassTypeId);
    final selectedInstructor =
        instructors.firstWhere((i) => i.id == _manualInstructorId);

    setState(() => _isCreatingManual = true);
    try {
      final newClassData = {
        'title': selectedClassType.name,
        'instructorId': selectedInstructor.id,
        'instructorName': selectedInstructor.fullName,
        'classDateTime': Timestamp.fromDate(_manualClassDateTime!),
        'duration': int.parse(_manualDurationController.text),
        'capacity': int.tryParse(_manualCapacityController.text.trim()) ??
            selectedClassType.defaultCapacity,
        'attendees': [],
        'branch': _manualBranch,
        'classStatus': 'active'
      };
      await _classService.createClass(newClassData);
      widget.onClassCreated();
      _showSnackBar('Ders başarıyla oluşturuldu.', isError: false);
      _manualFormKey.currentState?.reset();
      setState(() {
        _manualClassDateTime = null;
        _manualCapacityController.clear();
        _manualDurationController.text = '50';
        _manualClassTypeId = null;
        _manualInstructorId = null;
      });
    } catch (e) {
      _showSnackBar(e.toString());
    } finally {
      if (mounted) setState(() => _isCreatingManual = false);
    }
  }

  Future<void> _handleAutoGeneratePreview(
      List<ClassTypeModel> classTypes, List<UserModel> instructors) async {
    if (!_autoFormKey.currentState!.validate()) return;
    if (_autoStartDate == null || _autoEndDate == null) {
      _showSnackBar('Lütfen başlangıç ve bitiş tarihleri seçin.');
      return;
    }
    if (_selectedDays.isEmpty) {
      _showSnackBar('Lütfen en az bir gün seçin.');
      return;
    }
    if (_selectedClassTypeIds.isEmpty) {
      _showSnackBar('Lütfen en az bir ders tipi seçin.');
      return;
    }

    final List<Map<String, dynamic>> classesToCreate = [];
    final location = tz.getLocation('Europe/Istanbul');
    final times = _autoTimesController.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    final instructor = instructors.firstWhere((i) => i.id == _autoInstructorId);

    for (DateTime date = _autoStartDate!;
        date.isBefore(_autoEndDate!.add(const Duration(days: 1)));
        date = date.add(const Duration(days: 1))) {
      if (_selectedDays.contains(date.weekday)) {
        for (final time in times) {
          final parts = time.split(':');
          final hour = int.tryParse(parts[0]) ?? 0;
          final minute = int.tryParse(parts[1]) ?? 0;
          final classDateTime = tz.TZDateTime(
              location, date.year, date.month, date.day, hour, minute);

          for (final typeId in _selectedClassTypeIds) {
            final classType = classTypes.firstWhere((ct) => ct.id == typeId);
            classesToCreate.add({
              'title': classType.name,
              'instructorId': instructor.id,
              'instructorName': instructor.fullName,
              'classDateTime': Timestamp.fromDate(classDateTime),
              'duration': 50,
              'capacity': classType.defaultCapacity,
              'attendees': [],
              'branch': _autoBranch,
              'classStatus': 'active'
            });
          }
        }
      }
    }

    if (classesToCreate.isEmpty) {
      _showSnackBar('Seçili kriterlere uygun ders bulunamadı.');
      return;
    }

    final bool? confirm = await showDialog(
        context: context,
        builder: (_) => AlertDialog(
              title: const Text('Onay'),
              content: Text(
                  '${classesToCreate.length} adet ders oluşturulacak. Onaylıyor musunuz?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('İptal')),
                ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Evet, Oluştur')),
              ],
            ));

    if (confirm != true) return;

    setState(() => _isGenerating = true);
    try {
      await _classService.createClassesInBatch(classesToCreate);
      widget.onClassCreated();
      _showSnackBar('${classesToCreate.length} ders başarıyla oluşturuldu.',
          isError: false);
    } catch (e) {
      _showSnackBar(e.toString());
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _initialDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Veri yüklenemedi: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(
              child: Text('Eğitmen veya ders tipi bulunamadı.'));
        }

        final List<UserModel> instructors = snapshot.data!['instructors'];
        final List<ClassTypeModel> classTypes = snapshot.data!['classTypes'];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildAutoGeneratorCard(context, classTypes, instructors),
              const SizedBox(height: 24),
              _buildManualCreatorCard(context, classTypes, instructors),
            ],
          ),
        );
      },
    );
  }

  Card _buildAutoGeneratorCard(BuildContext context,
      List<ClassTypeModel> classTypes, List<UserModel> instructors) {
    final weekDays = {
      'Pzt': 1,
      'Sal': 2,
      'Çar': 3,
      'Per': 4,
      'Cum': 5,
      'Cmt': 6,
      'Paz': 7
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _autoFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Otomatik Ders Oluşturucu',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _autoBranch,
                items: ['Konyaaltı', 'Kültür']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) => setState(() => _autoBranch = val!),
                decoration: const InputDecoration(
                    labelText: 'Şube', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                validator: (v) => v == null ? 'Lütfen eğitmen seçin' : null,
                value: _autoInstructorId,
                items: instructors
                    .map((i) =>
                        DropdownMenuItem(value: i.id, child: Text(i.fullName)))
                    .toList(),
                onChanged: (val) => setState(() => _autoInstructorId = val),
                decoration: const InputDecoration(
                    labelText: 'Eğitmen', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _buildDateField("Başlangıç", _autoStartDate,
                        (date) => setState(() => _autoStartDate = date))),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildDateField("Bitiş", _autoEndDate,
                        (date) => setState(() => _autoEndDate = date))),
              ]),
              const SizedBox(height: 12),
              Text("Uygulanacak Günler",
                  style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: 8.0,
                children: weekDays.entries
                    .map((entry) => FilterChip(
                          label: Text(entry.key),
                          selected: _selectedDays.contains(entry.value),
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _selectedDays.add(entry.value);
                            } else {
                              _selectedDays.remove(entry.value);
                            }
                          }),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _autoTimesController,
                decoration: const InputDecoration(
                    labelText: 'Saatler (virgülle ayırın)',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Text("Oluşturulacak Ders Tipleri",
                  style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: 8.0,
                children: classTypes
                    .map((ct) => FilterChip(
                          label: Text(ct.name),
                          selected: _selectedClassTypeIds.contains(ct.id),
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _selectedClassTypeIds.add(ct.id);
                            } else {
                              _selectedClassTypeIds.remove(ct.id);
                            }
                          }),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isGenerating
                    ? null
                    : () => _handleAutoGeneratePreview(classTypes, instructors),
                child: _isGenerating
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(color: Colors.white))
                    : const Text('Dersleri Oluştur'),
              )
            ],
          ),
        ),
      ),
    );
  }

  Card _buildManualCreatorCard(BuildContext context,
      List<ClassTypeModel> classTypes, List<UserModel> instructors) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _manualFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Manuel Yeni Ders Oluştur',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _manualBranch,
                items: ['Konyaaltı', 'Kültür']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) => setState(() => _manualBranch = val!),
                decoration: const InputDecoration(
                    labelText: 'Şube', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                validator: (v) => v == null ? 'Lütfen ders tipi seçin' : null,
                value: _manualClassTypeId,
                items: classTypes
                    .map((ct) =>
                        DropdownMenuItem(value: ct.id, child: Text(ct.name)))
                    .toList(),
                onChanged: (val) => setState(() => _manualClassTypeId = val),
                decoration: const InputDecoration(
                    labelText: 'Ders Tipi', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                validator: (v) => v == null ? 'Lütfen eğitmen seçin' : null,
                value: _manualInstructorId,
                items: instructors
                    .map((i) =>
                        DropdownMenuItem(value: i.id, child: Text(i.fullName)))
                    .toList(),
                onChanged: (val) => setState(() => _manualInstructorId = val),
                decoration: const InputDecoration(
                    labelText: 'Eğitmen', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _manualDurationController,
                  decoration: const InputDecoration(
                      labelText: 'Süre (dakika)', border: OutlineInputBorder()),
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Süre girin' : null),
              const SizedBox(height: 12),
              TextFormField(
                controller: _manualCapacityController,
                decoration: const InputDecoration(
                    labelText: 'Kapasite',
                    hintText: 'Varsayılan için boş bırakın',
                    border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null &&
                      value.isNotEmpty &&
                      int.tryParse(value) == null) {
                    return 'Lütfen geçerli bir sayı girin.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12.0),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                    side: BorderSide(color: Colors.grey.shade600)),
                title: Text(_manualClassDateTime == null
                    ? 'Tarih ve Saat Seç'
                    : DateFormat('dd.MM.yyyy HH:mm')
                        .format(_manualClassDateTime!)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                      context: context,
                      initialDate: _manualClassDateTime ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100));
                  if (date == null || !mounted) return;
                  final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(
                          _manualClassDateTime ?? DateTime.now()));
                  if (time == null) return;
                  setState(() => _manualClassDateTime = DateTime(
                      date.year, date.month, date.day, time.hour, time.minute));
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: _isCreatingManual
                    ? null
                    : () => _handleManualCreateClass(classTypes, instructors),
                child: _isCreatingManual
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(color: Colors.white))
                    : const Text('Dersi Oluştur'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateField(
      String label, DateTime? value, Function(DateTime) onSelect) {
    return TextFormField(
      readOnly: true,
      controller: TextEditingController(
          text: value == null ? '' : DateFormat('dd.MM.yyyy').format(value)),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        suffixIcon: const Icon(Icons.calendar_today),
      ),
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        if (date != null) {
          onSelect(date);
        }
      },
      validator: (v) => v == null || v.isEmpty ? 'Tarih seçin' : null,
    );
  }
}
