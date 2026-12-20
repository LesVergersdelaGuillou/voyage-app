import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../models.dart';
import '../../services.dart';

class OverviewTab extends StatefulWidget {
  final Trip trip;
  final void Function(Trip) onSave;
  const OverviewTab({super.key, required this.trip, required this.onSave});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  Future<void> _pickDates() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 730)),
      initialDateRange: widget.trip.startDate != null && widget.trip.endDate != null
          ? DateTimeRange(start: widget.trip.startDate!, end: widget.trip.endDate!)
          : null,
    );
    if (range != null) {
      widget.onSave(widget.trip.copyWith(startDate: range.start, endDate: range.end));
    }
  }

  Future<void> _editDestination() async {
    final query = TextEditingController();
    final cur = TextEditingController(text: widget.trip.currency);
    var results = <AddressSuggestion>[];
    var searching = false;
    AddressSuggestion? selected;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Destination & monnaie 🇬🇷'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: query,
                decoration: const InputDecoration(
                    labelText: 'Adresse, ville... (ex: Oia, Santorin)',
                    suffixIcon: Icon(Icons.search)),
                onSubmitted: (_) async {
                  setSt(() => searching = true);
                  results = await searchAddress(query.text);
                  setSt(() => searching = false);
                },
              ),
              if (searching) const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator())
              else ...results.map((a) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.place, color: Colors.blueAccent),
                    title: Text(a.label, style: const TextStyle(fontSize: 13)),
                    onTap: () {
                      selected = a;
                      Navigator.pop(ctx);
                    },
                  )),
              TextField(controller: cur, decoration: const InputDecoration(labelText: 'Devise (ex: GBP, USD, EUR)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                if (selected == null && query.text.trim().isNotEmpty) {
                  selected = AddressSuggestion(query.text.trim(), 0, 0);
                }
                Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
    if (selected != null) {
      String lat = selected!.lat.toString();
      String lon = selected!.lon.toString();
      if (selected!.lat == 0) {
        final geo = await WeatherService().geocode(selected!.label);
        if (geo != null) {
          lat = geo['lat'].toString();
          lon = geo['lon'].toString();
        }
      }
      widget.onSave(widget.trip.copyWith(
        destination: selected!.label,
        currency: cur.text.trim().toUpperCase().isEmpty ? 'EUR' : cur.text.trim().toUpperCase(),
        weatherLat: lat,
        weatherLon: lon,
      ));
    }
  }

  void _addParticipant() {
    final name = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajouter un participant (ami...)'),
        content: TextField(controller: name, decoration: const InputDecoration(labelText: 'Prénom')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isNotEmpty) {
                widget.onSave(widget.trip.copyWith(participants: [
                  ...widget.trip.participants,
                  Participant(id: const Uuid().v4(), name: name.text.trim()),
                ]));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _addChecklistItem() {
    final label = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('À ne pas oublier ✅'),
        content: TextField(controller: label, decoration: const InputDecoration(labelText: 'Ex: passeports, chargeurs...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              if (label.text.trim().isNotEmpty) {
                widget.onSave(widget.trip.copyWith(checklist: [
                  ...widget.trip.checklist,
                  ChecklistItem(id: const Uuid().v4(), label: label.text.trim()),
                ]));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _addCustomField() {
    final label = TextEditingController();
    final value = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau critère personnel ➕'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: label, decoration: const InputDecoration(labelText: 'Nom (ex: assurance)')),
          TextField(controller: value, decoration: const InputDecoration(labelText: 'Valeur')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              if (label.text.trim().isNotEmpty) {
                widget.onSave(widget.trip.copyWith(customFields: [
                  ...widget.trip.customFields,
                  CustomField(id: const Uuid().v4(), label: label.text.trim(), value: value.text.trim()),
                ]));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    final dates = t.startDate != null
        ? '${DateFormat('dd/MM/yyyy').format(t.startDate!)} → ${t.endDate != null ? DateFormat('dd/MM/yyyy').format(t.endDate!) : '?'}'
        : 'Choisir les dates du séjour';
    final done = t.checklist.where((c) => c.done).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionCard('📍 Destination', [
          ListTile(
            title: Text(t.destination.isEmpty ? 'Définir la destination' : t.destination),
            subtitle: Text('Devise : ${t.currency}'),
            trailing: const Icon(Icons.edit),
            onTap: _editDestination,
          ),
        ]),
        _sectionCard('📅 Dates du séjour', [
          ListTile(
            title: Text(dates),
            trailing: const Icon(Icons.calendar_month),
            onTap: _pickDates,
          ),
        ]),
        _sectionCard('👥 Participants (${t.participants.length})', [
          ...t.participants.map((p) => ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(p.name),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => widget.onSave(t.copyWith(
                      participants: t.participants.where((x) => x.id != p.id).toList())),
                ),
              )),
          ListTile(
            leading: const Icon(Icons.person_add, color: Colors.green),
            title: const Text('Ajouter un ami...'),
            onTap: _addParticipant,
          ),
        ]),
        _sectionCard('✅ À ne pas oublier ($done/${t.checklist.length})', [
          ...t.checklist.map((c) => CheckboxListTile(
                value: c.done,
                title: Text(c.label,
                    style: TextStyle(
                        decoration: c.done ? TextDecoration.lineThrough : null)),
                onChanged: (v) => widget.onSave(t.copyWith(checklist: [
                      ...t.checklist
                          .map((x) => x.id == c.id ? ChecklistItem(id: c.id, label: c.label, done: v ?? false) : x)
                    ])),
              )),
          ListTile(
            leading: const Icon(Icons.add_task, color: Colors.green),
            title: const Text('Ajouter une tâche...'),
            onTap: _addChecklistItem,
          ),
        ]),
        _sectionCard('➕ Mes critères perso', [
          ...t.customFields.map((f) => ListTile(
                leading: const Icon(Icons.star_outline),
                title: Text(f.label),
                subtitle: Text(f.value),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => widget.onSave(t.copyWith(
                      customFields: t.customFields.where((x) => x.id != f.id).toList())),
                ),
              )),
          ListTile(
            leading: const Icon(Icons.add, color: Colors.green),
            title: const Text('Ajouter un critère...'),
            onTap: _addCustomField,
          ),
        ]),
      ],
    );
  }

  Widget _sectionCard(String title, List<Widget> children) => Card(
        margin: const EdgeInsets.only(bottom: 14),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              ...children,
            ],
          ),
        ),
      );
}
