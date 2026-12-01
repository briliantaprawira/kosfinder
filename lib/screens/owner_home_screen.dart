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

  const OwnerHomeScreen({super.key, this.onAddKos});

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
            return _OwnerKosCard(
              kos: kos,
              onTap: () => _openEditKos(kos),
            );
          },
        );
    }
  }
}

class _OwnerKosCard extends StatelessWidget {
  final Kos kos;
  final VoidCallback? onTap;

  const _OwnerKosCard({required this.kos, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(kos.nama),
        subtitle: Text('${kos.area}\n${formatRupiah(kos.harga)}/bulan'),
        isThreeLine: true,
        trailing: kos.penuh
            ? Chip(
                label: const Text('Penuh'),
                backgroundColor: Theme.of(context).colorScheme.errorContainer,
              )
            : null,
      ),
    );
  }
}

