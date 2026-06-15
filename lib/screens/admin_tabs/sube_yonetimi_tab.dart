import 'package:flutter/material.dart';
import 'package:tua_pilates_mobil/models/branch_model.dart';
import 'package:tua_pilates_mobil/services/admin_service.dart';

class SubeYonetimiTab extends StatefulWidget {
  const SubeYonetimiTab({super.key});

  @override
  State<SubeYonetimiTab> createState() => _SubeYonetimiTabState();
}

class _SubeYonetimiTabState extends State<SubeYonetimiTab>
    with AutomaticKeepAliveClientMixin {
  final AdminService _adminService = AdminService();
  final TextEditingController _branchNameController = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _branchNameController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _addBranch() async {
    final branchName = _branchNameController.text.trim();
    if (branchName.isEmpty) {
      _showSnackBar('Şube adı boş olamaz.');
      return;
    }

    FocusScope.of(context).unfocus();
    try {
      await _adminService.addBranch(branchName);
      _branchNameController.clear();
      _showSnackBar('Şube başarıyla eklendi.', isError: false);
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  Future<void> _deleteBranch(BranchModel branch) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Şubeyi Sil'),
        content:
            Text('"${branch.name}" şubesini silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('İptal')),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Evet, Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _adminService.deleteBranch(branch.id);
        _showSnackBar('Şube başarıyla silindi.', isError: false);
      } catch (e) {
        _showSnackBar(e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _branchNameController,
                  decoration: const InputDecoration(labelText: 'Yeni Şube Adı'),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _addBranch,
                icon: const Icon(Icons.add),
                label: const Text('Ekle'),
              ),
            ],
          ),
          const Divider(height: 32),
          Expanded(
            child: StreamBuilder<List<BranchModel>>(
              stream: _adminService.getBranchesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Hata: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('Henüz şube eklenmemiş.'));
                }
                final branches = snapshot.data!;
                return ListView.builder(
                  itemCount: branches.length,
                  itemBuilder: (context, index) {
                    final branch = branches[index];
                    return Card(
                      child: ListTile(
                        title: Text(branch.name),
                        trailing: IconButton(
                          icon: Icon(Icons.delete_outline,
                              color: Colors.red.shade700),
                          onPressed: () => _deleteBranch(branch),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
