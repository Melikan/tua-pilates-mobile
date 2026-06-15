import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/screens/admin_tabs/widgets/change_password_dialog.dart';

class PanelimTab extends StatelessWidget {
  final UserModel userModel;

  const PanelimTab({super.key, required this.userModel});

  void _showChangePasswordDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const ChangePasswordDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final activePackages = userModel.packages.where((p) {
      final expiryDate = p.expiryDate.toDate();
      return expiryDate.isAfter(now) && p.classesRemaining > 0;
    }).toList();

    activePackages.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

    final totalClasses =
        activePackages.fold<int>(0, (sum, p) => sum + p.classesRemaining);

    final nextExpiry = activePackages.isNotEmpty
        ? activePackages.first.expiryDate.toDate()
        : null;

    final DateFormat formatter = DateFormat('dd.MM.yyyy');
    final formattedExpiryDate =
        nextExpiry != null ? formatter.format(nextExpiry) : '-';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hoş Geldin,',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: Colors.grey.shade600)),
          Text(
            userModel.fullName,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                  child: _buildInfoCard(context,
                      icon: Icons.self_improvement,
                      title: 'Toplam Kalan Ders',
                      value: totalClasses.toString())),
              const SizedBox(width: 16),
              Expanded(
                  child: _buildInfoCard(context,
                      icon: Icons.event_available,
                      title: 'En Yakın Paket Bitişi',
                      value: formattedExpiryDate)),
            ],
          ),
          const SizedBox(height: 24),
          Text('Hesap Ayarları', style: Theme.of(context).textTheme.titleLarge),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lock_outline),
            title: const Text('Şifre Değiştir'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showChangePasswordDialog(context),
          )
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context,
      {required IconData icon, required String title, required String value}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon,
                size: 32, color: Theme.of(context).colorScheme.secondary),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
