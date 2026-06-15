// lib/dialogs/manage_user_dialog.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // YAZIM HATASI DÜZELTİLDİ
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';

class ManageUserDialog extends StatefulWidget {
  final UserModel user;
  final Future<void> Function() onSetAdminStatus;
  final Future<void> Function() onSetInstructorStatus;
  final Future<void> Function() onDeleteUser;
  final Future<void> Function(String, DateTime) onUpdatePackageExpiry;

  const ManageUserDialog({
    super.key,
    required this.user,
    required this.onSetAdminStatus,
    required this.onSetInstructorStatus,
    required this.onDeleteUser,
    required this.onUpdatePackageExpiry,
  });

  @override
  State<ManageUserDialog> createState() => _ManageUserDialogState();
}

class _ManageUserDialogState extends State<ManageUserDialog> {
  // TURUNCU UYARIYI GİDERMEK İÇİN BU SATIR BURADAN KALDIRILDI.

  String _getRoleText(UserModel user) {
    if (user.isAdmin) return 'Admin';
    if (user.role == 'instructor') return 'Eğitmen';
    return 'Üye';
  }

  Future<void> _pickAndUpdateExpiry(PigeonUserDetails pkg) async {
    if (pkg.id == null) return;

    final DateTime oldExpiry = pkg.expiryDate.toDate();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: oldExpiry,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      locale: const Locale('tr', 'TR'),
      helpText: 'Yeni bitiş tarihini seç',
    );
    if (picked != null && mounted) {
      final newDate = DateTime(picked.year, picked.month, picked.day,
          oldExpiry.hour, oldExpiry.minute);
      await widget.onUpdatePackageExpiry(pkg.id!, newDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    // TURUNCU UYARIYI GİDERMEK İÇİN DEĞİŞKEN BURADA TANIMLANDI.
    final dateFmt = DateFormat('dd.MM.yyyy', 'tr_TR');

    final sortedPackages = List<PigeonUserDetails>.from(widget.user.packages);
    sortedPackages.sort((a, b) => b.assignedAt.compareTo(a.assignedAt));

    return AlertDialog(
      title: Text('${widget.user.fullName} • Üye Yönetimi'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 540),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                    child: Text(widget.user.fullName.isNotEmpty
                        ? widget.user.fullName[0].toUpperCase()
                        : '?')),
                title: Text(widget.user.fullName),
                subtitle: Text(widget.user.email),
                trailing: Chip(
                  label: Text(_getRoleText(widget.user)),
                  backgroundColor: widget.user.isAdmin
                      ? Colors.blue.shade50
                      : widget.user.role == 'instructor'
                          ? Colors.teal.shade50
                          : Colors.grey.shade200,
                  side: BorderSide(
                      color: widget.user.isAdmin
                          ? Colors.blue.shade300
                          : widget.user.role == 'instructor'
                              ? Colors.teal.shade300
                              : Colors.grey.shade400),
                ),
              ),
              const SizedBox(height: 12),
              Text('Paketler', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (sortedPackages.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade100,
                      border: Border.all(color: Colors.grey.shade300)),
                  child: const Text('Bu üyeye tanımlı paket bulunmuyor.'),
                )
              else
                Column(
                  children: sortedPackages
                      .map((pkg) => Card(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                          child: Text(
                                              'Paket #${pkg.id?.substring(0, 8) ?? '...'}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall)),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.green.shade200)),
                                        child: Text(
                                            '${pkg.classesRemaining} / ${pkg.classesAssigned} ders'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    children: [
                                      _InfoChip(
                                          icon: Icons.event_available,
                                          label: 'Tanımlama',
                                          value: dateFmt
                                              .format(pkg.assignedAt.toDate())),
                                      _InfoChip(
                                          icon: Icons.event_busy,
                                          label: 'Bitiş',
                                          value: dateFmt
                                              .format(pkg.expiryDate.toDate())),
                                      _InfoChip(
                                          icon: Icons.calendar_month,
                                          label: 'Süre',
                                          value: '${pkg.durationWeeks} hafta'),
                                      _InfoChip(
                                          icon: Icons.payments,
                                          label: 'Ücret',
                                          value:
                                              '${pkg.price.toStringAsFixed(0)} TL'),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                          icon: const Icon(Icons.date_range),
                                          label: const Text(
                                              'Bitiş Tarihini Güncelle'),
                                          onPressed: () =>
                                              _pickAndUpdateExpiry(pkg)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ))
                      .toList(),
                ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: widget.onSetAdminStatus,
                    icon: const Icon(Icons.admin_panel_settings),
                    label: Text(
                        widget.user.isAdmin ? 'Adminliği Al' : 'Admin Yap'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: widget.onSetInstructorStatus,
                    icon: const Icon(Icons.sports_kabaddi),
                    label: Text(widget.user.role == 'instructor'
                        ? 'Eğitmenliği Al'
                        : 'Eğitmen Yap'),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: widget.user.role == 'instructor'
                            ? Colors.orange
                            : Colors.teal,
                        side: BorderSide(
                          color: widget.user.role == 'instructor'
                              ? Colors.orange.shade200
                              : Colors.teal.shade200,
                        )),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: widget.onDeleteUser,
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Üyeyi Kalıcı Olarak Sil'),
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
            child: const Text('Kapat')),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoChip(
      {required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18, color: Colors.grey.shade700),
      label: RichText(
        text: TextSpan(
          style: DefaultTextStyle.of(context).style,
          children: [
            TextSpan(
                text: '$label: ',
                style: const TextStyle(fontWeight: FontWeight.w300)),
            TextSpan(
                text: value,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      shape: StadiumBorder(side: BorderSide(color: Colors.grey.shade300)),
      backgroundColor: Colors.grey.shade100,
    );
  }
}
