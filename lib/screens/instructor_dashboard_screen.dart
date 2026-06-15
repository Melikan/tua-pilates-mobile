import 'package:flutter/material.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/screens/instructor_tabs/egitmen_ders_olustur_tab.dart';
import 'package:tua_pilates_mobil/screens/instructor_tabs/egitmen_derslerim_tab.dart';
import 'package:tua_pilates_mobil/services/auth_service.dart';

class InstructorDashboardScreen extends StatefulWidget {
  final UserModel instructor;
  const InstructorDashboardScreen({super.key, required this.instructor});

  @override
  State<InstructorDashboardScreen> createState() =>
      _InstructorDashboardScreenState();
}

class _InstructorDashboardScreenState extends State<InstructorDashboardScreen> {
  final GlobalKey<EgitmenDerslerimTabState> _derslerimKey = GlobalKey();

  void _refreshClassList() {
    _derslerimKey.currentState?.refreshClasses();
  }

  Future<void> _showLogoutConfirmationDialog(BuildContext context) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Çıkış yapmak istediğinize emin misiniz?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Vazgeç')),
          ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Evet, Çıkış Yap')),
        ],
      ),
    );
    if (confirm == true) {
      await AuthService().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Eğitmen Paneli'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => _showLogoutConfirmationDialog(context),
              tooltip: 'Çıkış Yap',
            )
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Derslerim', icon: Icon(Icons.fitness_center)),
              Tab(text: 'Ders Oluştur', icon: Icon(Icons.add_circle)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            EgitmenDerslerimTab(
                key: _derslerimKey, instructor: widget.instructor),
            EgitmenDersOlusturTab(
              instructor: widget.instructor,
              onClassCreated: _refreshClassList,
            ),
          ],
        ),
      ),
    );
  }
}
