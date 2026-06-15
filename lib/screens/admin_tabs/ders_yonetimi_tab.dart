import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/attendee_model.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';
import 'package:tua_pilates_mobil/services/class_service.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/widgets/attendees_dialog.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/widgets/edit_class_dialog.dart';

class DersYonetimiTab extends StatefulWidget {
  const DersYonetimiTab({super.key});
  @override
  DersYonetimiTabState createState() => DersYonetimiTabState();
}

class DersYonetimiTabState extends State<DersYonetimiTab>
    with AutomaticKeepAliveClientMixin {
  final ClassService _classService = ClassService();
  final AdminService _adminService = AdminService();
  String _selectedBranchFilter = 'Tümü';
  bool _showPastClasses = false;
  bool _showOnlyMyClasses = false;
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  int _streamKey = 0;
  Timer? _timer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void refreshClasses() {
    setState(() => _streamKey++);
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _showAttendeesDialog(ClassModel classModel) async {
    showDialog(
      context: context,
      builder: (context) {
        return FutureBuilder<List<Attendee>>(
          future: _adminService.getAttendeesWithDetails(classModel.id),
          builder: (context, snapshot) {
            return AttendeesDialog(
              classTitle: classModel.title,
              isLoading: snapshot.connectionState == ConnectionState.waiting,
              attendees: snapshot.data ?? [],
              isAdmin: true,
              onCancelBooking: (attendee) async {
                Navigator.of(context).pop();
                await _handleAdminCancelBooking(attendee, classModel.id);
              },
              // onAddAttendee parametresi kaldırıldı.
            );
          },
        );
      },
    );
  }

  Future<void> _handleAdminCancelBooking(
      Attendee attendee, String classId) async {
    try {
      await _adminService.cancelBookingAndRefund(
        userId: attendee.userId,
        classId: classId,
        bookingId: attendee.bookingId,
        packageId: attendee.packageId,
      );
      _showSnackBar('Rezervasyon başarıyla iptal edildi.', isError: false);
      refreshClasses();
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  Future<void> _showEditClassDialog(ClassModel classModel) async {
    final List<String> branches = ['Konyaaltı', 'Kültür'];
    final updatedData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) =>
          EditClassDialog(classModel: classModel, branches: branches),
    );
    if (updatedData != null && mounted) {
      try {
        await _classService.updateClass(classModel.id, updatedData);
        _showSnackBar('Ders güncellendi.', isError: false);
      } catch (e) {
        _showSnackBar(e.toString());
      }
    }
  }

  Future<void> _handleDeleteClass(ClassModel classModel) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dersi Sil'),
        content: Text(
            '"${classModel.title}" dersini silmek istediğinize emin misiniz? Bu işlem katılımcıların haklarını iade edebilir.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Hayır')),
          ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Evet, Sil')),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final resultMessage =
          await _classService.deleteClassAndRefund(classModel);
      _showSnackBar(resultMessage, isError: false);
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    _buildBranchButton('Tümü'),
                    _buildBranchButton('Konyaaltı'),
                    _buildBranchButton('Kültür'),
                  ],
                ),
              ),
              SwitchListTile(
                title: const Text('Tamamlanan Dersleri Göster'),
                value: _showPastClasses,
                onChanged: (bool value) =>
                    setState(() => _showPastClasses = value),
              ),
              SwitchListTile(
                title: const Text('Sadece Benim Derslerimi Göster'),
                value: _showOnlyMyClasses,
                onChanged: (bool value) =>
                    setState(() => _showOnlyMyClasses = value),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<ClassModel>>(
            key: ValueKey('$_streamKey-$_showPastClasses'),
            stream: _classService.getClassesStream(
                branch: _selectedBranchFilter,
                fetchPastClasses: _showPastClasses),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text("Hata: ${snapshot.error}"));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                    child: Text("Gösterilecek ders bulunamadı."));
              }

              var classes = snapshot.data!;

              if (_showOnlyMyClasses && _currentUserId != null) {
                classes = classes
                    .where((c) => c.instructorId == _currentUserId)
                    .toList();
              }

              if (!_showPastClasses) {
                classes = classes
                    .where((c) => c.classDateTime.isAfter(DateTime.now()))
                    .toList();
              }

              if (classes.isEmpty) {
                return const Center(
                    child: Text("Filtrelere uygun ders bulunamadı."));
              }

              return RefreshIndicator(
                onRefresh: () async => refreshClasses(),
                child: ListView.builder(
                  itemCount: classes.length,
                  itemBuilder: (context, index) {
                    final classModel = classes[index];
                    final isPast =
                        classModel.classDateTime.isBefore(DateTime.now());

                    return Card(
                      color: isPast ? Colors.grey.shade200 : null,
                      child: ListTile(
                        leading: Tooltip(
                          message: isPast ? "Tamamlandı" : "Yaklaşan",
                          child: Icon(
                              isPast
                                  ? Icons.check_circle
                                  : Icons.watch_later_outlined,
                              color: isPast
                                  ? Colors.green.shade600
                                  : Colors.orange.shade800),
                        ),
                        title: Text(
                            '${classModel.title} - ${classModel.branch}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(DateFormat('dd.MM.yyyy HH:mm', 'tr_TR')
                            .format(classModel.classDateTime)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                                icon: Icon(Icons.visibility,
                                    color: Colors.grey.shade600),
                                onPressed: () =>
                                    _showAttendeesDialog(classModel),
                                tooltip: 'Katılımcıları Gör'),
                            IconButton(
                                icon: Icon(Icons.edit,
                                    color: Colors.blue.shade700),
                                onPressed: () =>
                                    _showEditClassDialog(classModel),
                                tooltip: 'Düzenle'),
                            IconButton(
                                icon: Icon(Icons.delete,
                                    color: Colors.red.shade700),
                                onPressed: () => _handleDeleteClass(classModel),
                                tooltip: 'Sil'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBranchButton(String title) {
    final bool isActive = _selectedBranchFilter == title;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedBranchFilter = title),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? Colors.white : Colors.black54,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
