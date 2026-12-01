import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/kos_provider.dart';
import 'kos_list_screen.dart' show formatRupiah;

class KosDetailScreen extends StatefulWidget {
  final String kosId;
  const KosDetailScreen({super.key, required this.kosId});

  @override
  State<KosDetailScreen> createState() => _KosDetailScreenState();
}

class _KosDetailScreenState extends State<KosDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<KosProvider>().loadDetail(widget.kosId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KosProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kos')),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, KosProvider provider) {
    switch (provider.detailStatus) {
      case KosStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case KosStatus.empty:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Kos tidak tersedia'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kembali ke daftar'),
              ),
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
                Text(provider.detailError ?? 'Terjadi kesalahan. Coba lagi.',
                    textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => provider.loadDetail(widget.kosId),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      case KosStatus.data:
        final kos = provider.detail!;
        final deskripsi = kos.deskripsi?.trim() ?? '';
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(kos.nama, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(kos.area),
            Text('${formatRupiah(kos.harga)}/bulan'),
            const SizedBox(height: 8),
            if (kos.penuh)
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  label: const Text('Penuh'),
                  backgroundColor: Theme.of(context).colorScheme.errorContainer,
                ),
              )
            else
              Text('Kamar kosong: ${kos.kamarKosong}'),
            const SizedBox(height: 8),
            Text('Kontak: ${kos.kontak}'),
            if (deskripsi.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Deskripsi', style: Theme.of(context).textTheme.titleMedium),
              Text(deskripsi),
            ],
            if (kos.fasilitas.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Fasilitas', style: Theme.of(context).textTheme.titleMedium),
              Wrap(
                spacing: 8,
                children: [for (final f in kos.fasilitas) Chip(label: Text(f))],
              ),
            ],
          ],
        );
    }
  }
}

