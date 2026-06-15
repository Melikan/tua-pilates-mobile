import 'package:flutter/material.dart';
import 'package:tua_pilates_mobil/models/booking_model.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/auth_service.dart';
import 'package:tua_pilates_mobil/services/booking_service.dart';
import 'package:tua_pilates_mobil/services/user_service.dart';
import 'package:tua_pilates_mobil/screens/tabs/panelim_tab.dart';
import 'package:tua_pilates_mobil/screens/tabs/ders_programi_tab.dart';
import 'package:tua_pilates_mobil/screens/tabs/rezervasyonlarim_tab.dart';

class DashboardScreen extends StatefulWidget {
  final UserModel userModel;

  const DashboardScreen({super.key, required this.userModel});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  late UserModel _currentUserModel;
  late Future<List<BookingModel>> _bookingsFuture;
  final BookingService _bookingService = BookingService();

  @override
  void initState() {
    super.initState();
    _currentUserModel = widget.userModel;
    _loadBookings();
  }

  void _loadBookings() {
    _bookingsFuture = _bookingService.getDetailedBookings(_currentUserModel.id);
  }

  // HATA DÜZELTİLDİ: 'async' kelimesi eklendi.
  Future<void> _refreshAllData() async {
    final updatedUserModel =
        await UserService().getUserData(_currentUserModel.id);
    setState(() {
      _currentUserModel = updatedUserModel;
      _loadBookings();
    });
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  Future<void> _showLogoutConfirmationDialog() async {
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
    return Scaffold(
      appBar: AppBar(
        title: Image.asset('assets/logo.png', height: 40),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _showLogoutConfirmationDialog,
            tooltip: 'Çıkış Yap',
          ),
        ],
      ),
      body: FutureBuilder<List<BookingModel>>(
        future: _bookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text("Veriler yüklenemedi: ${snapshot.error}"));
          }

          final bookings = snapshot.data ?? [];

          final List<Widget> widgetOptions = [
            PanelimTab(userModel: _currentUserModel),
            DersProgramiTab(
                onBookingUpdate: _refreshAllData, userBookings: bookings),
            RezervasyonlarimTab(
                userModel: _currentUserModel,
                bookings: bookings,
                onBookingUpdate: _refreshAllData),
          ];

          return IndexedStack(
            index: _selectedIndex,
            children: widgetOptions,
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_rounded), label: 'Panelim'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_rounded), label: 'Ders Programı'),
          BottomNavigationBarItem(
              icon: Icon(Icons.list_alt_rounded), label: 'Rezervasyonlarım'),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
