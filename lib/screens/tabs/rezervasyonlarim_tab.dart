import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/booking_model.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/booking_service.dart';

class RezervasyonlarimTab extends StatefulWidget {
  final UserModel userModel;
  final List<BookingModel> bookings;
  final Future<void> Function() onBookingUpdate;

  const RezervasyonlarimTab({
    super.key,
    required this.userModel,
    required this.bookings,
    required this.onBookingUpdate,
  });

  @override
  State<RezervasyonlarimTab> createState() => _RezervasyonlarimTabState();
}

class _RezervasyonlarimTabState extends State<RezervasyonlarimTab> {
  final BookingService _bookingService = BookingService();

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? Theme.of(context).colorScheme.error : Colors.green,
      ),
    );
  }

  Future<void> _handleCancelBooking(BookingModel booking) async {
    final bool? confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Rezervasyonu İptal Et'),
              content: const Text(
                  'Bu rezervasyonu iptal etmek istediğinize emin misiniz? Ders hakkınız iade edilecektir.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Vazgeç')),
                ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Evet, İptal Et')),
              ],
            ));

    if (confirm != true) return;

    try {
      await _bookingService.cancelBooking(booking);
      await widget.onBookingUpdate();
      _showSnackBar('Rezervasyon başarıyla iptal edildi.', isError: false);
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookings = widget.bookings;

    if (bookings.isEmpty) {
      return RefreshIndicator(
          onRefresh: widget.onBookingUpdate,
          child: Stack(
            children: [
              ListView(), // RefreshIndicator'ın çalışması için
              const Center(child: Text('Hiç rezervasyonunuz bulunmamaktadır.')),
            ],
          ));
    }

    final now = DateTime.now();
    final upcoming = bookings
        .where((b) =>
            b.status == 'active' && b.classDetails!.classDateTime.isAfter(now))
        .toList();
    final past = bookings
        .where((b) =>
            b.status != 'active' || b.classDetails!.classDateTime.isBefore(now))
        .toList();

    past.sort((a, b) =>
        b.classDetails!.classDateTime.compareTo(a.classDetails!.classDateTime));

    return RefreshIndicator(
      onRefresh: widget.onBookingUpdate,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildSectionTitle(
              'Yaklaşan Rezervasyonlar', Icons.watch_later_outlined),
          const SizedBox(height: 8),
          if (upcoming.isEmpty)
            const Text('Yaklaşan rezervasyonunuz bulunmamaktadır.')
          else
            ...upcoming
                .map((booking) => _buildBookingCard(booking, isUpcoming: true)),
          const SizedBox(height: 24),
          _buildSectionTitle('Geçmiş Rezervasyonlar', Icons.history),
          const SizedBox(height: 8),
          if (past.isEmpty)
            const Text('Geçmiş rezervasyonunuz bulunmamaktadır.')
          else
            ...past.map(
                (booking) => _buildBookingCard(booking, isUpcoming: false)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildBookingCard(BookingModel booking, {required bool isUpcoming}) {
    final classDetails = booking.classDetails!;
    final classTime = classDetails.classDateTime;
    final formatter = DateFormat('dd.MM.yyyy, HH:mm', 'tr_TR');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    classDetails.title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(formatter.format(classTime)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            if (isUpcoming)
              TextButton(
                onPressed: () => _handleCancelBooking(booking),
                child: const Text('İptal Et'),
              )
            else
              Chip(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                label: Text(
                  booking.status == 'cancelled' ? 'İptal Edildi' : 'Tamamlandı',
                ),
                labelStyle: TextStyle(
                    color: booking.status == 'cancelled'
                        ? Colors.redAccent.shade700
                        : Colors.green.shade700,
                    fontWeight: FontWeight.bold),
                backgroundColor: booking.status == 'cancelled'
                    ? Colors.red.shade50
                    : Colors.green.shade50,
              ),
          ],
        ),
      ),
    );
  }
}
