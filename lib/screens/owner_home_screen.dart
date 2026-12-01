import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart' show KosStatus;
import '../providers/owner_kos_provider.dart';
import 'kos_form_screen.dart';
import 'kos_list_screen.dart' show formatRupiah;

class OwnerHomeScreen extends StatefulWidget {
  final VoidCallback? onAddKos;
  final void Function(Kos kos)? onDeleteKos;

  const OwnerHomeScreen({super.key, this.onAddKos, this.onDeleteKos});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OwnerKosProvider>().load();
    });
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _openAddKos() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const KosFormScreen()),
    );
  }

  Future<void> _openEditKos(Kos kos) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => KosFormScreen(initialKos: kos)),
    );
  }

  Future<void> _confirmDeleteKos(Kos kos) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kos'),
        content: Text(
          'Yakin ingin menghapus "${kos.nama}"? Data yang dihapus tidak dapat dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ownerKos = context.read<OwnerKosProvider>();
    final ok = await ownerKos.delete(kos.id);
    if (!mounted || ok) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ownerKos.submitError ?? 'Terjadi kesalahan. Coba lagi.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ownerKos = context.watch<OwnerKosProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda Pemilik'),
        actions: [
          TextButton(
            onPressed: auth.busy ? null : _logout,
            child: const Text('Logout'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAddKos ?? _openAddKos,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kos'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              auth.email ?? '-',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Expanded(child: _buildBody(ownerKos)),
        ],
      ),
    );
  }

  Widget _buildBody(OwnerKosProvider provider) {
    switch (provider.status) {
      case KosStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case KosStatus.empty:
        return const Center(child: Text('Anda belum menambah kos'));
      case KosStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  provider.errorMessage ?? 'Terjadi kesalahan. Coba lagi.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: provider.load,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      case KosStatus.data:
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
          itemCount: provider.items.length,
          itemBuilder: (_, i) {
            final kos = provider.items[i];
            final canManage = provider.isOwnedByCurrentUser(kos);
            return _OwnerKosCard(
              kos: kos,
              canManage: canManage,
              onEdit: canManage ? () => _openEditKos(kos) : null,
              onDelete: !canManage || provider.submitting
                  ? null
                  : () {
                      if (widget.onDeleteKos != null) {
                        widget.onDeleteKos!(kos);
                      } else {
                        _confirmDeleteKos(kos);
                      }
                    },
            );
          },
        );
    }
  }
}

class _OwnerKosCard extends StatelessWidget {
  final Kos kos;
  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _OwnerKosCard({
    required this.kos,
    required this.canManage,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            onTap: onEdit,
            title: Text(kos.nama),
            subtitle: Text('${kos.area}\n${formatRupiah(kos.harga)}/bulan'),
            isThreeLine: true,
            trailing: kos.penuh
                ? Chip(
                    label: const Text('Penuh'),
                    backgroundColor:
                        Theme.of(context).colorScheme.errorContainer,
                  )
                : null,
          ),
          if (canManage)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Ubah'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

