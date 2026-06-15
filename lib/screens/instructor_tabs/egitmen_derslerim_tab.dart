// lib/screens/instructor_tabs/egitmen_derslerim_tab.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/widgets/attendees_dialog.dart';
import 'package:tua_pilates_mobil/services/class_service.dart';
import 'package:tua_pilates_mobil/models/attendee_model.dart';

class EgitmenDerslerimTab extends StatefulWidget {
  final UserModel instructor;
  const EgitmenDerslerimTab({super.key, required this.instructor});

  @override
  EgitmenDerslerimTabState createState() => EgitmenDerslerimTabState();
}

class EgitmenDerslerimTabState extends State<EgitmenDerslerimTab> {
  final ClassService _classService = ClassService();
  final AdminService _adminService = AdminService();
  int _streamKey = 0;

  bool _showPastClasses = false;

  void refreshClasses() {
    setState(() => _streamKey++);
  }

  Future<void> _showAttendeesDialog(ClassModel classModel) async {
    showDialog(
      context: context,
      builder: (context) => FutureBuilder<List<Attendee>>(
        future: _adminService.getAttendeesWithDetails(classModel.id),
        builder: (context, snapshot) {
          return AttendeesDialog(
            classTitle: classModel.title,
            isLoading: snapshot.connectionState == ConnectionState.waiting,
            attendees: snapshot.data ?? [],
            isAdmin: false, // Eğitmen, admin yetkilerine sahip değil.
            // onCancelBooking ve onAddAttendee parametrelerini göndermiyoruz,
            // çünkü `isAdmin` false olduğunda bu butonlar zaten görünmeyecek.
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          title: const Text("Tamamlanan Dersleri Göster"),
          value: _showPastClasses,
          onChanged: (val) {
            setState(() {
              _showPastClasses = val;
              refreshClasses();
            });
          },
        ),
        Expanded(
          child: StreamBuilder<List<ClassModel>>(
            key: ValueKey(_streamKey),
            stream: _classService.getClassesStream(
              instructorId: widget.instructor.id,
              fetchPastClasses: true,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text("Hata: ${snapshot.error}"));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                    child: Text("Hiç dersiniz bulunmamaktadır."));
              }

              var classes = snapshot.data!;
              classes.sort(
                (a, b) => a.classDateTime.compareTo(b.classDateTime),
              );

              classes = classes.where((c) {
                final isPast = c.classDateTime.isBefore(DateTime.now());
                if (!_showPastClasses && isPast) return false;
                return true;
              }).toList();

              if (classes.isEmpty) {
                return const Center(
                    child: Text("Filtrelere uygun ders bulunamadı."));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(8.0),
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
                              : Colors.orange.shade800,
                        ),
                      ),
                      title: Text('${classModel.title} - ${classModel.branch}'),
                      subtitle: Text(DateFormat('dd.MM.yyyy HH:mm', 'tr_TR')
                          .format(classModel.classDateTime)),
                      trailing: IconButton(
                        icon: const Icon(Icons.visibility),
                        onPressed: () => _showAttendeesDialog(classModel),
                        tooltip: 'Katılımcıları Gör',
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
