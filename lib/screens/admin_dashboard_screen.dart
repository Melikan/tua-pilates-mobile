// lib/screens/admin_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:tua_pilates_mobil/services/auth_service.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/uye_yonetimi_tab.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/ders_yonetimi_tab.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/ders_olustur_tab.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/sube_yonetimi_tab.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/raporlar_tab.dart';
// YENİ: Yeni sekmeyi import ediyoruz
import 'package:tua_pilates_mobil/screens/admin_tabs/uye_rezervasyon_tab.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final GlobalKey<DersYonetimiTabState> _dersYonetimiKey = GlobalKey();

  void _refreshClassList() {
    _dersYonetimiKey.currentState?.refreshClasses();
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
      // signOut static olmadığı için bir instance oluşturmak daha güvenli
      await AuthService().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    // GÜNCELLENDİ: Sekme sayısını 6'ya çıkarıyoruz
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Paneli'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => _showLogoutConfirmationDialog(context),
              tooltip: 'Çıkış Yap',
            )
          ],
          bottom: const TabBar(
            isScrollable: true,
            // GÜNCELLENDİ: Yeni sekmeyi ekliyoruz
            tabs: [
              Tab(text: 'Üyeler', icon: Icon(Icons.people)),
              Tab(text: 'Dersler', icon: Icon(Icons.fitness_center)),
              Tab(
                  text: 'Rezervasyon',
                  icon: Icon(Icons.person_add_alt_1)), // YENİ SEKME
              Tab(text: 'Oluştur', icon: Icon(Icons.add_circle)),
              Tab(text: 'Şubeler', icon: Icon(Icons.store)),
              Tab(text: 'Raporlar', icon: Icon(Icons.bar_chart)),
            ],
          ),
        ),
        // GÜNCELLENDİ: Yeni sekmenin içeriğini ekliyoruz
        body: TabBarView(
          children: [
            const UyeYonetimiTab(),
            DersYonetimiTab(key: _dersYonetimiKey),
            const UyeRezervasyonTab(), // YENİ SEKME İÇERİĞİ
            DersOlusturTab(onClassCreated: _refreshClassList),
            const SubeYonetimiTab(),
            const RaporlarTab(),
          ],
        ),
      ),
    );
  }
}
