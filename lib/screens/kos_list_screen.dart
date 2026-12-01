import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../models/kos_filter.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import 'about_screen.dart';
import 'filter_sheet.dart';
import 'kos_detail_screen.dart';
import 'login_screen.dart';
import 'owner_home_screen.dart';

class KosListScreen extends StatefulWidget {
  const KosListScreen({super.key});

  @override
  State<KosListScreen> createState() => _KosListScreenState();
}

class _KosListScreenState extends State<KosListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<KosProvider>().load();
    });
  }

  Future<void> _openPemilik() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (ok != true || !mounted) return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const OwnerHomeScreen()),
    );
    if (mounted) {
      context.read<KosProvider>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KosProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          TextButton(
            onPressed: _openPemilik,
            child: const Text('Pemilik'),
          ),
          IconButton(
            tooltip: 'Filter',
            icon: Icon(provider.filter.isEmpty
                ? Icons.filter_list
                : Icons.filter_list_alt),
            onPressed: () => showFilterSheet(context),
          ),
          IconButton(
            tooltip: 'Tentang',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari area (mis. Singaraja)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: provider.setArea,
            ),
          ),
          Expanded(child: _buildBody(provider)),
        ],
      ),
    );
  }

  Widget _buildBody(KosProvider provider) {
    switch (provider.status) {
      case KosStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case KosStatus.empty:
        final searching = provider.area.trim().isNotEmpty;
        final filtering = !provider.filter.isEmpty;
        if (!searching && !filtering) {
          return const Center(child: Text('Belum ada kos'));
        }
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Kos tidak ditemukan'),
              if (filtering) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => provider.setFilter(KosFilter.empty),
                  child: const Text('Reset filter'),
                ),
              ],
            ],
          ),
        );
      case KosStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(provider.errorMessage ?? 'Terjadi kesalahan. Coba lagi.',
                    textAlign: TextAlign.center),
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
          padding: const EdgeInsets.all(12),
          itemCount: provider.items.length,
          itemBuilder: (_, i) => _KosCard(kos: provider.items[i]),
        );
    }
  }
}

String formatRupiah(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp $buf';
}

class _KosCard extends StatelessWidget {
  final Kos kos;
  const _KosCard({required this.kos});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => KosDetailScreen(kosId: kos.id))),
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

