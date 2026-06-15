import 'package:flutter/material.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';

class RaporlarTab extends StatefulWidget {
  const RaporlarTab({super.key});

  @override
  State<RaporlarTab> createState() => _RaporlarTabState();
}

class _RaporlarTabState extends State<RaporlarTab> {
  final AdminService _adminService = AdminService();

  late Future<List<UserModel>> _instructorsFuture;
  String? _selectedInstructorId;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  bool _isLoading = false;
  Map<String, dynamic>? _reportData;

  @override
  void initState() {
    super.initState();
    _instructorsFuture = _adminService.getInstructors();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _generateReport() async {
    if (_selectedInstructorId == null) {
      _showSnackBar('Lütfen bir eğitmen seçin.');
      return;
    }
    setState(() {
      _isLoading = true;
      _reportData = null;
    });

    try {
      final data = await _adminService.generateInstructorReport(
        instructorId: _selectedInstructorId!,
        month: _selectedMonth,
        year: _selectedYear,
      );
      setState(() {
        _reportData = data;
      });
    } catch (e) {
      _showSnackBar('Rapor oluşturulurken hata: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: FutureBuilder<List<UserModel>>(
        future: _instructorsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            return const Center(
                child: Text('Rapor oluşturmak için eğitmen bulunamadı.'));
          }

          final instructors = snapshot.data!;
          if (_selectedInstructorId == null) {
            _selectedInstructorId = instructors.first.id;
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildFilters(instructors),
              const SizedBox(height: 24),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_reportData != null)
                _buildReportWidgets()
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilters(List<UserModel> instructors) {
    final months = List.generate(12, (index) => index + 1);
    final years = List.generate(5, (index) => DateTime.now().year - index);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Filtreler", style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedInstructorId,
              items: instructors
                  .map((inst) => DropdownMenuItem(
                      value: inst.id, child: Text(inst.fullName)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedInstructorId = val),
              decoration: const InputDecoration(
                  labelText: 'Eğitmen', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedMonth,
                    items: months
                        .map((m) =>
                            DropdownMenuItem(value: m, child: Text('$m. Ay')))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedMonth = val!),
                    decoration: const InputDecoration(
                        labelText: 'Ay', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedYear,
                    items: years
                        .map((y) => DropdownMenuItem(
                            value: y, child: Text(y.toString())))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedYear = val!),
                    decoration: const InputDecoration(
                        labelText: 'Yıl', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _generateReport,
              icon: const Icon(Icons.search),
              label: const Text('Rapor Oluştur'),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildReportWidgets() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text("Rapor Sonuçları", style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: [
            _ReportCard(
                title: 'Toplam Ders',
                value: _reportData!['totalClasses'].toString(),
                icon: Icons.fitness_center,
                color: Colors.blue),
            _ReportCard(
                title: 'Toplam Katılımcı',
                value: _reportData!['totalAttendees'].toString(),
                icon: Icons.groups,
                color: Colors.green),
            _ReportCard(
                title: 'Gelmediği Ders',
                value: _reportData!['instructorNoShowCount'].toString(),
                icon: Icons.event_busy,
                color: Colors.orange),
            _ReportCard(
                title: 'Yaklaşık Ciro',
                value: '${_reportData!['totalRevenue'].toStringAsFixed(2)} TL',
                icon: Icons.payments,
                color: Colors.purple),
          ],
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _ReportCard(
      {required this.title,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Container(
        padding: const EdgeInsets.all(16),
        width: 160,
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
