import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/kos_filter.dart';
import '../providers/kos_provider.dart';

/// Menampilkan bottom sheet Filter.
Future<void> showFilterSheet(BuildContext context) {
  final provider = context.read<KosProvider>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => ChangeNotifierProvider<KosProvider>.value(
      value: provider,
      child: const FilterSheet(),
    ),
  );
}

class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key});

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final TextEditingController _min;
  late final TextEditingController _max;
  late final Set<String> _fasilitas;
  String? _error;

  @override
  void initState() {
    super.initState();
    final f = context.read<KosProvider>().filter;
    _min = TextEditingController(text: f.minHarga?.toString() ?? '');
    _max = TextEditingController(text: f.maxHarga?.toString() ?? '');
    _fasilitas = {...f.fasilitas};
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    final filter = KosFilter(
      minHarga: int.tryParse(_min.text.trim()),
      maxHarga: int.tryParse(_max.text.trim()),
      fasilitas: [
        for (final o in kFasilitasOptions)
          if (_fasilitas.contains(o)) o,
      ],
    );
    if (!filter.valid) {
      setState(() => _error = 'Harga minimum tidak boleh melebihi harga maksimum.');
      return;
    }
    context.read<KosProvider>().setFilter(filter);
    Navigator.of(context).pop();
  }

  void _reset() {
    context.read<KosProvider>().setFilter(KosFilter.empty.reset());
    Navigator.of(context).pop();
  }

  Widget _priceField(TextEditingController c, String label) => Expanded(
        child: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filter', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Row(children: [
            _priceField(_min, 'Harga minimum'),
            const SizedBox(width: 12),
            _priceField(_max, 'Harga maksimum'),
          ]),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 8),
          for (final o in kFasilitasOptions)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(o),
              value: _fasilitas.contains(o),
              onChanged: (v) => setState(() {
                if (v == true) {
                  _fasilitas.add(o);
                } else {
                  _fasilitas.remove(o);
                }
              }),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    onPressed: _reset, child: const Text('Reset'))),
            const SizedBox(width: 12),
            Expanded(
                child: ElevatedButton(
                    onPressed: _apply, child: const Text('Terapkan'))),
          ]),
        ],
      ),
    );
  }
}

