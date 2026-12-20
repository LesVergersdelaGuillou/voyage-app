import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../models.dart';

class PackingTab extends StatefulWidget {
  final Trip trip;
  final void Function(Trip) onSave;
  const PackingTab({super.key, required this.trip, required this.onSave});

  @override
  State<PackingTab> createState() => _PackingTabState();
}

class _PackingTabState extends State<PackingTab> {
  static const categories = ['Vêtements', 'Toilette', 'Documents', 'Électronique', 'Accessoires', 'Autre'];

  void _addItem() {
    final label = TextEditingController();
    final weight = TextEditingController();
    var category = categories.first;
    String? ownerId = widget.trip.participants.isNotEmpty
        ? widget.trip.participants.first.id
        : null;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Article de bagage 🧳'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: label, decoration: const InputDecoration(labelText: 'Article (ex: 3 t-shirts)')),
              DropdownButtonFormField<String>(
                value: category,
                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setSt(() => category = v!),
                decoration: const InputDecoration(labelText: 'Catégorie'),
              ),
              if (widget.trip.participants.length > 1)
                DropdownButtonFormField<String>(
                  value: ownerId,
                  items: widget.trip.participants
                      .map((p) => DropdownMenuItem(value: p.id, child: Text('Emporté par ${p.name}')))
                      .toList(),
                  onChanged: (v) => setSt(() => ownerId = v),
                  decoration: const InputDecoration(labelText: 'Qui l\'emporte ? (évite les doublons)'),
                ),
              TextField(controller: weight, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Poids (g) pour le pèse-bagages')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                if (label.text.trim().isNotEmpty) {
                  widget.onSave(widget.trip.copyWith(packing: [
                    ...widget.trip.packing,
                    PackingItem(
                      id: const Uuid().v4(),
                      label: label.text.trim(),
                      category: category,
                      ownerId: ownerId,
                      weightGrams: double.tryParse(weight.text.replaceAll(',', '.')) ?? 0,
                    ),
                  ]));
                }
                Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    final packed = t.packing.where((p) => p.packed).length;
    final totalWeight = t.packing.fold<double>(0, (s, p) => s + (p.weightGrams ?? 0));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _stat('✅ Emballé', '$packed/${t.packing.length}'),
                _stat('⚖️ Poids total', '${(totalWeight / 1000).toStringAsFixed(2)} kg'),
                _stat('🧳 Cabine', 'max ${t.cabinWeightKg} kg'),
                _stat('🛫 Soute', 'max ${t.holdWeightKg} kg'),
              ]),
              if (totalWeight / 1000 > t.cabinWeightKg)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('⚠️ Le poids total dépasse la limite cabine !',
                      style: TextStyle(color: Colors.redAccent)),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        ...categories.map((cat) {
          final items = t.packing.where((p) => p.category == cat).toList();
          if (items.isEmpty) return const SizedBox.shrink();
          final ownerName = (String? id) =>
              t.participants.where((p) => p.id == id).map((p) => p.name).firstOrNull;
          return Card(
            key: ValueKey(cat),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Text(cat, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                ...items.map((p) => CheckboxListTile(
                      value: p.packed,
                      title: Text(p.label, style: TextStyle(decoration: p.packed ? TextDecoration.lineThrough : null)),
                      subtitle: Text([
                        if (p.weightGrams != null && p.weightGrams! > 0) '${p.weightGrams!.toInt()} g',
                        if (t.participants.length > 1 && p.ownerId != null) 'chez ${ownerName(p.ownerId)}',
                      ].join(' • ')),
                      onChanged: (v) => widget.onSave(t.copyWith(packing: [
                            ...t.packing.map((x) => x.id == p.id ? PackingItem(id: x.id, label: x.label, category: x.category, packed: v ?? false, ownerId: x.ownerId, weightGrams: x.weightGrams) : x)
                          ])),
                    )),
              ]),
            ),
          );
        }),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _addItem,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter un article'),
        ),
      ],
    );
  }

  Widget _stat(String label, String value) => Column(children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ]);
}
