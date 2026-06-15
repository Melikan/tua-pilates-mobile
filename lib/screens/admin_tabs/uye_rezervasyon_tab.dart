// lib/screens/admin_tabs/uye_rezervasyon_tab.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';
import 'package:tua_pilates_mobil/services/class_service.dart';

class UyeRezervasyonTab extends StatefulWidget {
  const UyeRezervasyonTab({super.key});

  @override
  State<UyeRezervasyonTab> createState() => _UyeRezervasyonTabState();
}

class _UyeRezervasyonTabState extends State<UyeRezervasyonTab> {
  final AdminService _adminService = AdminService();
  final ClassService _classService = ClassService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  List<UserModel> _allUsers = [];
  List<ClassModel> _allClasses = [];
  bool _isLoading = true;

  UserModel? _selectedUser;
  PigeonUserDetails? _selectedPackage;
  DateTime? _selectedDate;
  ClassModel? _selectedClass;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      // Bu listener artık StatefulBuilder içinde kullanılacak
    });
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final results = await Future.wait([
        _adminService.getAllUsers(),
        _classService.getClassesStream(fetchPastClasses: false).first,
      ]);

      final users = results[0] as List<UserModel>;
      final classes = results[1] as List<ClassModel>;

      if (mounted) {
        setState(() {
          _allUsers = users;
          _allClasses = classes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Veriler yüklenirken hata oluştu: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _handleSubmit() async {
    if (_selectedUser == null ||
        _selectedPackage == null ||
        _selectedClass == null) {
      _showSnackBar('Lütfen tüm alanları doldurun.');
      return;
    }

    final bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rezervasyonu Onayla'),
        content: Text(
            '${_selectedUser!.fullName} adlı üyeyi "${_selectedClass!.title}" dersine kaydetmek üzeresiniz. Onaylıyor musunuz?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Vazgeç')),
          ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Evet, Kaydet')),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await _adminService.addAttendeeToClass(
        userId: _selectedUser!.id,
        classId: _selectedClass!.id,
        packageId: _selectedPackage!.id!,
      );
      _showSnackBar('Rezervasyon başarıyla oluşturuldu.', isError: false);
      setState(() {
        _selectedUser = null;
        _selectedPackage = null;
        _selectedDate = null;
        _selectedClass = null;
        _isLoading = false;
      });
    } catch (e) {
      _showSnackBar(e.toString());
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showUserSelectionDialog() async {
    // Diyalog açılmadan önce arama metnini temizle
    _searchController.clear();
    _searchQuery = '';

    final UserModel? result = await showDialog<UserModel>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final filteredUsers = _searchQuery.isEmpty
                ? _allUsers
                : _allUsers
                    .where((user) =>
                        user.fullName.toLowerCase().contains(_searchQuery))
                    .toList();

            return AlertDialog(
              title: const Text('Üye Seç'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _searchController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Üye adıyla ara...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) => setDialogState(
                          () => _searchQuery = value.toLowerCase()),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filteredUsers.length,
                        itemBuilder: (context, index) {
                          final user = filteredUsers[index];
                          return ListTile(
                            title: Text(user.fullName),
                            subtitle: Text(user.email),
                            onTap: () {
                              Navigator.of(context).pop(user);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Kapat'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedUser = result;
        _selectedPackage = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePackages = _selectedUser?.packages
            .where((p) =>
                p.classesRemaining > 0 &&
                p.expiryDate.toDate().isAfter(DateTime.now()))
            .toList() ??
        [];

    final filteredClasses = _selectedDate == null
        ? <ClassModel>[]
        : _allClasses.where((c) {
            final classDate = c.classDateTime;
            return classDate.year == _selectedDate!.year &&
                classDate.month == _selectedDate!.month &&
                classDate.day == _selectedDate!.day;
          }).toList();

    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Manuel Üye Rezervasyonu',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 24),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(
                            color: Theme.of(context)
                                    .inputDecorationTheme
                                    .border
                                    ?.borderSide
                                    .color ??
                                Colors.grey),
                      ),
                      title: Text(_selectedUser == null
                          ? '1. Üyeyi Seçmek İçin Tıklayın'
                          : _selectedUser!.fullName),
                      trailing: const Icon(Icons.search),
                      onTap: _showUserSelectionDialog,
                    ),
                    const SizedBox(height: 16),
                    if (_selectedUser != null)
                      DropdownButtonFormField<PigeonUserDetails>(
                        value: _selectedPackage,
                        hint: const Text('Paket Seçin'),
                        items: activePackages
                            .map((pkg) => DropdownMenuItem(
                                  value: pkg,
                                  child: Text(
                                      '${pkg.classesRemaining} Hak - Bitiş: ${DateFormat('dd.MM.yy').format(pkg.expiryDate.toDate())}',
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (pkg) =>
                            setState(() => _selectedPackage = pkg),
                        decoration: InputDecoration(
                          labelText: '2. Paket',
                          border: const OutlineInputBorder(),
                          errorText:
                              activePackages.isEmpty ? 'Aktif paket yok' : null,
                        ),
                      ),
                    const SizedBox(height: 16),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(
                            color: Theme.of(context)
                                    .inputDecorationTheme
                                    .border
                                    ?.borderSide
                                    .color ??
                                Colors.grey),
                      ),
                      title: Text(_selectedDate == null
                          ? '3. Ders Tarihini Seç'
                          : DateFormat('dd MMMM yyyy, EEEE', 'tr_TR')
                              .format(_selectedDate!)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                          locale: const Locale('tr', 'TR'),
                        );
                        if (pickedDate != null) {
                          setState(() {
                            _selectedDate = pickedDate;
                            _selectedClass = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_selectedDate != null)
                      DropdownButtonFormField<ClassModel>(
                        value: _selectedClass,
                        hint: const Text('Ders Seçin'),
                        items: filteredClasses
                            .map((cls) => DropdownMenuItem(
                                  value: cls,
                                  child: Text(
                                      '${cls.title} - ${DateFormat('HH:mm').format(cls.classDateTime)} (${cls.branch})'),
                                ))
                            .toList(),
                        onChanged: (cls) =>
                            setState(() => _selectedClass = cls),
                        decoration: InputDecoration(
                          labelText: '4. Ders',
                          border: const OutlineInputBorder(),
                          errorText: filteredClasses.isEmpty
                              ? 'Bu tarihte ders yok'
                              : null,
                        ),
                      ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: (_selectedUser != null &&
                              _selectedPackage != null &&
                              _selectedClass != null)
                          ? _handleSubmit
                          : null,
                      style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16)),
                      child: const Text('Rezervasyonu Oluştur'),
                    ),
                  ],
                ),
              ),
            ),
          );
  }
}
