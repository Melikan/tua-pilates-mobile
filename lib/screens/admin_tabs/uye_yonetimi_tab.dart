// lib/screens/admin_tabs/uye_yonetimi_tab.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/widgets/assign_package_dialog.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/widgets/manage_user_dialog.dart';

class UyeYonetimiTab extends StatefulWidget {
  const UyeYonetimiTab({super.key});

  @override
  State<UyeYonetimiTab> createState() => _UyeYonetimiTabState();
}

class _UyeYonetimiTabState extends State<UyeYonetimiTab>
    with AutomaticKeepAliveClientMixin {
  final AdminService _adminService = AdminService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _streamKey = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  void _showAssignPackageDialog(UserModel user) {
    showDialog<void>(
      context: context,
      builder: (context) => AssignPackageDialog(
        user: user,
        onPackageAssigned: () => setState(() => _streamKey++),
      ),
    );
  }

  // GÜNCELLENDİ: "onSetInstructorStatus" parametresi eklendi.
  void _showManageUserDialog(UserModel user) {
    showDialog<void>(
      context: context,
      builder: (context) => ManageUserDialog(
        user: user,
        onSetAdminStatus: () => _handleSetAdminStatus(user),
        // YENİ: Eğitmen durumu fonksiyonunu dialog'a gönderiyoruz.
        onSetInstructorStatus: () => _handleSetInstructorStatus(user),
        onDeleteUser: () => _handleDeleteUser(user),
        onUpdatePackageExpiry: (packageId, newDate) =>
            _handleUpdatePackageExpiry(user, packageId, newDate),
      ),
    ).then((_) => setState(() => _streamKey++));
  }

  Future<bool> _showConfirmationDialog(String title, String content) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(content),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Hayır'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Evet'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _handleSetAdminStatus(UserModel user) async {
    final confirm = await _showConfirmationDialog(
      'Admin Durumu',
      '"${user.fullName}" adlı kullanıcıyı ${user.isAdmin ? "adminlikten çıkarmak" : "admin yapmak"} istediğinize emin misiniz?',
    );
    if (!confirm) return;
    try {
      await _adminService.updateUser(user.id, {'isAdmin': !user.isAdmin});
      _showSnackBar('Admin durumu güncellendi.', isError: false);
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  // YENİ FONKSİYON: Kullanıcının eğitmen durumunu günceller.
  Future<void> _handleSetInstructorStatus(UserModel user) async {
    final isCurrentlyInstructor = user.role == 'instructor';
    final newRole = isCurrentlyInstructor ? 'member' : 'instructor';

    final confirm = await _showConfirmationDialog(
      'Eğitmen Durumu',
      '"${user.fullName}" adlı kullanıcıyı ${isCurrentlyInstructor ? "eğitmenlikten çıkarmak" : "eğitmen yapmak"} istediğinize emin misiniz?',
    );

    if (!confirm) return;
    try {
      await _adminService.updateUser(user.id, {'role': newRole});
      _showSnackBar(
          'Kullanıcı rolü "${newRole == 'instructor' ? 'Eğitmen' : 'Üye'}" olarak güncellendi.',
          isError: false);
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  Future<void> _handleDeleteUser(UserModel user) async {
    final confirm = await _showConfirmationDialog(
      'Üyeyi Sil',
      'DİKKAT: "${user.fullName}" adlı üyeyi kalıcı olarak silmek istediğinize emin misiniz? Bu işlem geri alınamaz.',
    );
    if (!confirm) return;
    try {
      await _adminService.deleteUser(user.id);
      _showSnackBar('Üye başarıyla silindi.', isError: false);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  Future<void> _handleUpdatePackageExpiry(
      UserModel user, String packageId, DateTime newDate) async {
    try {
      final updatedPackages = user.packages.map((p) {
        if (p.id == packageId) {
          return PigeonUserDetails(
            id: p.id,
            name: p.name,
            classesAssigned: p.classesAssigned,
            classesRemaining: p.classesRemaining,
            assignedAt: p.assignedAt,
            expiryDate: Timestamp.fromDate(newDate),
            price: p.price,
            durationWeeks: p.durationWeeks,
          );
        }
        return p;
      }).toList();

      final updatedPackagesForFirestore =
          updatedPackages.map((p) => p.toMap()).toList();

      await _adminService
          .updateUser(user.id, {'packages': updatedPackagesForFirestore});
      _showSnackBar('Paket süresi güncellendi.', isError: false);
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
                labelText: 'Üye Adıyla Ara...', prefixIcon: Icon(Icons.search)),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<UserModel>>(
            key: ValueKey(_streamKey),
            stream: _adminService.getUsersStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Hata: ${snapshot.error}'));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('Kayıtlı üye bulunamadı.'));
              }

              final users = snapshot.data!;
              final filteredUsers = _searchQuery.isEmpty
                  ? users
                  : users
                      .where((user) =>
                          user.fullName.toLowerCase().contains(_searchQuery))
                      .toList();

              return RefreshIndicator(
                onRefresh: () async => setState(() => _streamKey++),
                child: ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                            child: Text(user.fullName.isNotEmpty
                                ? user.fullName[0].toUpperCase()
                                : '?')),
                        title: Text(user.fullName),
                        subtitle: Text(user.email),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.add_card,
                                  color: Colors.green.shade700),
                              onPressed: () => _showAssignPackageDialog(user),
                              tooltip: 'Paket Ekle',
                            ),
                            IconButton(
                              icon: Icon(Icons.manage_accounts,
                                  color: Colors.blue.shade700),
                              onPressed: () => _showManageUserDialog(user),
                              tooltip: 'Yönet',
                            ),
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
}
