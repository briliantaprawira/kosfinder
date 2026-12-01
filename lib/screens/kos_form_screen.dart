import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../models/kos_filter.dart';
import '../providers/auth_provider.dart';
import '../providers/owner_kos_provider.dart';
import '../validators/kos_form_validator.dart';
import 'login_screen.dart';

class KosFormScreen extends StatefulWidget {
  final Kos? initialKos;

  const KosFormScreen({super.key, this.initialKos});

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _areaController = TextEditingController();
  final _hargaController = TextEditingController();
  final _kamarController = TextEditingController();
  final _kontakController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final Set<String> _fasilitas = {};
  String? _errorMessage;
  bool _redirecting = false;

  bool get _isEdit => widget.initialKos != null;

  @override
  void initState() {
    super.initState();
    final kos = widget.initialKos;
    if (kos != null) {
      _namaController.text = kos.nama;
      _areaController.text = kos.area;
      _hargaController.text = kos.harga.toString();
      _kamarController.text = kos.kamarKosong.toString();
      _kontakController.text = kos.kontak;
      _deskripsiController.text = kos.deskripsi ?? '';
      _fasilitas.addAll(kos.fasilitas);
    }
  }

  void _redirectToLogin() {
    if (_redirecting || !mounted) return;
    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });
  }

  @override
  void dispose() {
    _namaController.dispose();
    _areaController.dispose();
    _hargaController.dispose();
    _kamarController.dispose();
    _kontakController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!context.read<AuthProvider>().isLoggedIn) {
      _redirectToLogin();
      return;
    }
    final ownerKos = context.read<OwnerKosProvider>();
    if (ownerKos.submitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _errorMessage = null);

    final deskripsi = _deskripsiController.text.trim();
    final kos = Kos(
      id: widget.initialKos?.id ?? '',
      ownerId: widget.initialKos?.ownerId ?? '',
      nama: _namaController.text.trim(),
      area: _areaController.text.trim(),
      harga: int.parse(_hargaController.text.trim()),
      kamarKosong: int.parse(_kamarController.text.trim()),
      kontak: _kontakController.text.trim(),
      deskripsi: deskripsi.isEmpty ? null : deskripsi,
      fasilitas: [
        for (final o in kFasilitasOptions)
          if (_fasilitas.contains(o)) o,
      ],
      createdAt: widget.initialKos?.createdAt,
    );

    final ok = _isEdit ? await ownerKos.update(kos) : await ownerKos.add(kos);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _errorMessage =
            ownerKos.submitError ?? 'Terjadi kesalahan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthProvider>().isLoggedIn;
    if (!isLoggedIn) {
      _redirectToLogin();
      return const Scaffold();
    }
    final submitting = context.watch<OwnerKosProvider>().submitting;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Kos' : 'Tambah Kos')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _namaController,
                enabled: !submitting,
                decoration: const InputDecoration(labelText: 'Nama Kos'),
                validator: KosFormValidator.validateNama,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _areaController,
                enabled: !submitting,
                decoration: const InputDecoration(
                  labelText: 'Area',
                  hintText: 'mis. Singaraja',
                ),
                validator: KosFormValidator.validateArea,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hargaController,
                enabled: !submitting,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Harga per Bulan (Rp)'),
                validator: KosFormValidator.validateHarga,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kamarController,
                enabled: !submitting,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Jumlah Kamar Kosong'),
                validator: KosFormValidator.validateKamarKosong,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kontakController,
                enabled: !submitting,
                decoration: const InputDecoration(
                  labelText: 'Kontak (WhatsApp / Telepon)',
                  helperText:
                      'Catatan: kontak bersifat publik dan dapat dilihat pencari kos.',
                  helperMaxLines: 2,
                ),
                validator: KosFormValidator.validateKontak,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsiController,
                enabled: !submitting,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Deskripsi (Opsional)'),
              ),
              const SizedBox(height: 16),
              Text(
                'Fasilitas (Opsional)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final option in kFasilitasOptions)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(option),
                  value: _fasilitas.contains(option),
                  onChanged: submitting
                      ? null
                      : (checked) => setState(() {
                            if (checked == true) {
                              _fasilitas.add(option);
                            } else {
                              _fasilitas.remove(option);
                            }
                          }),
                ),
              const SizedBox(height: 16),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _errorMessage!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              FilledButton(
                onPressed: submitting ? null : _submit,
                child: submitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

