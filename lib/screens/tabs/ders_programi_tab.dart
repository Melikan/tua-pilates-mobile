import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/booking_model.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';
import 'package:tua_pilates_mobil/services/booking_service.dart';
import 'package:tua_pilates_mobil/services/class_service.dart';

class DersProgramiTab extends StatefulWidget {
  final Future<void> Function() onBookingUpdate;
  final List<BookingModel> userBookings;

  const DersProgramiTab({
    super.key,
    required this.onBookingUpdate,
    required this.userBookings,
  });

  @override
  State<DersProgramiTab> createState() => _DersProgramiTabState();
}

class _DersProgramiTabState extends State<DersProgramiTab> {
  final ClassService _classService = ClassService();
  final BookingService _bookingService = BookingService();

  String _selectedBranch = 'Konyaaltı';
  DateTime? _selectedDate;
  final Map<String, bool> _bookingStatus = {};
  late Set<String> _activeBookingIds;

  @override
  void initState() {
    super.initState();
    _updateActiveBookings();
  }

  @override
  void didUpdateWidget(covariant DersProgramiTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userBookings != oldWidget.userBookings) {
      _updateActiveBookings();
    }
  }

  void _updateActiveBookings() {
    _activeBookingIds = widget.userBookings
        .where((b) => b.status == 'active')
        .map((b) => b.classId)
        .toSet();
  }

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

  Future<void> _handleBooking(String classId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar('Rezervasyon yapmak için giriş yapmalısınız.');
      return;
    }

    setState(() => _bookingStatus[classId] = true);

    try {
      await _bookingService.bookClass(classId, user.uid);
      await widget.onBookingUpdate();
      _showSnackBar('Rezervasyon başarıyla yapıldı!', isError: false);
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _bookingStatus[classId] = false);
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('tr', 'TR'),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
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
                    _buildBranchButton('Konyaaltı'),
                    _buildBranchButton('Kültür'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _selectedDate == null
                          ? 'Tarih Seç'
                          : DateFormat('dd MMMM yyyy', 'tr_TR')
                              .format(_selectedDate!),
                    ),
                    onPressed: () => _selectDate(context),
                  ),
                  if (_selectedDate != null)
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.redAccent),
                      onPressed: () => setState(() => _selectedDate = null),
                      tooltip: 'Filtreyi Temizle',
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<ClassModel>>(
            stream: _classService.getClassesStream(
                branch: _selectedBranch, date: _selectedDate),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text("Hata: ${snapshot.error}"));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                    child: Text("Seçili kriterlere uygun ders bulunamadı."));
              }

              final classes = snapshot.data!;
              return ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: classes.length,
                itemBuilder: (context, index) {
                  final classModel = classes[index];
                  final isBooked = _activeBookingIds.contains(classModel.id);
                  final isFull =
                      classModel.attendees.length >= classModel.capacity;
                  final isBooking = _bookingStatus[classModel.id] ?? false;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(classModel.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(classModel.instructorName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(color: Colors.grey.shade600)),
                          const Divider(height: 24),
                          _buildInfoRow(
                              Icons.calendar_today,
                              DateFormat('dd.MM.yyyy, EEEE', 'tr_TR')
                                  .format(classModel.classDateTime)),
                          const SizedBox(height: 8),
                          _buildInfoRow(Icons.access_time,
                              '${DateFormat('HH:mm').format(classModel.classDateTime)} (${classModel.duration} dakika)'),
                          const SizedBox(height: 8),
                          _buildInfoRow(Icons.groups,
                              'Kalan Yer: ${classModel.capacity - classModel.attendees.length}'),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 44),
                              backgroundColor: (isFull || isBooked)
                                  ? Colors.grey
                                  : Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: (isFull || isBooking || isBooked)
                                ? null
                                : () => _handleBooking(classModel.id),
                            child: isBooking
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 3))
                                : Text(isBooked
                                    ? 'Kayıtlı'
                                    : (isFull
                                        ? 'Kontenjan Dolu'
                                        : 'Rezervasyon Yap')),
                          ),
                        ],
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

  Widget _buildBranchButton(String title) {
    final bool isActive = _selectedBranch == title;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedBranch = title;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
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

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(children: [
      Icon(icon, size: 16, color: Colors.grey.shade700),
      const SizedBox(width: 8),
      Text(text),
    ]);
  }
}
