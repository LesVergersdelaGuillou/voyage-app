import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../models.dart';

class LogisticsTab extends StatelessWidget {
  final Trip trip;
  final void Function(Trip) onSave;
  const LogisticsTab({super.key, required this.trip, required this.onSave});

  static const kVehicles = [
    'Audi A5 TDI 163 cv micro-hybride (perso)',
    'Autre véhicule...',
  ];

  Future<DateTime?> _pickDateTime(BuildContext ctx, DateTime? initial) async {
    final date = await showDatePicker(
      context: ctx,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null) return null;
    if (!ctx.mounted) return null;
    final time = await showTimePicker(
        context: ctx, initialTime: TimeOfDay.fromDateTime(initial ?? DateTime.now()));
    return DateTime(date.year, date.month, date.day, time?.hour ?? 12, time?.minute ?? 0);
  }

  void _addTransport(BuildContext context) {
    final label = TextEditingController();
    final cost = TextEditingController();
    final details = TextEditingController();
    final flight = TextEditingController();
    final ship = TextEditingController();
    final tickets = TextEditingController();
    final vehicleCtrl = TextEditingController();
    final fuel = TextEditingController();
    var mode = TransportMode.voiture;
    var vehicleChoice = kVehicles.first;
    DateTime? departure;
    DateTime? arrival;
    DateTime? checkin;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Étape / correspondance 🚗✈️⛴️'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<TransportMode>(
                value: mode,
                items: TransportMode.values
                    .map((m) => DropdownMenuItem(value: m, child: Text(transportModeLabel(m))))
                    .toList(),
                onChanged: (v) => setSt(() => mode = v!),
                decoration: const InputDecoration(labelText: 'Moyen de transport'),
              ),
              TextField(controller: label, decoration: const InputDecoration(labelText: 'Trajet (ex: Paris → Rome)')),
              if (mode == TransportMode.voiture) ...[
                DropdownButtonFormField<String>(
                  value: vehicleChoice,
                  items: kVehicles
                      .map((v) => DropdownMenuItem(value: v, child: Text(v, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setSt(() => vehicleChoice = v!),
                  decoration: const InputDecoration(labelText: 'Quelle voiture ? 🚙'),
                  isExpanded: true,
                ),
                if (vehicleChoice == 'Autre véhicule...')
                  TextField(controller: vehicleCtrl, decoration: const InputDecoration(labelText: 'Véhicule utilisé (marque, modèle...)')),
                TextField(
                  controller: fuel,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Carburant prévu sur place (€) — ex: véhicule de location ⛽'),
                ),
              ],
              if (mode == TransportMode.avion)
                TextField(controller: flight, decoration: const InputDecoration(labelText: 'Numéro de vol (ex: AF1234) ✈️')),
              if (mode == TransportMode.ferry) ...[
                TextField(controller: ship, decoration: const InputDecoration(labelText: 'Nom du navire / compagnie ⛴️')),
                TextField(controller: tickets, decoration: const InputDecoration(labelText: 'Numéros de billets (séparés par des virgules) 🎫')),
              ],
              if (mode == TransportMode.avion || mode == TransportMode.ferry)
                TextField(
                  controller: tickets,
                  decoration: const InputDecoration(labelText: 'Numéros de billets 🎫 (si connus)'),
                ),
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(departure == null ? 'Départ (date + heure)' : 'Départ : ${DateFormat('dd/MM/yyyy HH:mm').format(departure!)}'),
                trailing: const Icon(Icons.schedule),
                onTap: () async {
                  final d = await _pickDateTime(ctx, departure);
                  if (d != null) setSt(() => departure = d);
                },
              ),
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(arrival == null ? 'Arrivée (date + heure)' : 'Arrivée : ${DateFormat('dd/MM/yyyy HH:mm').format(arrival!)}'),
                trailing: const Icon(Icons.schedule),
                onTap: () async {
                  final d = await _pickDateTime(ctx, arrival);
                  if (d != null) setSt(() => arrival = d);
                },
              ),
              if (mode == TransportMode.avion || mode == TransportMode.ferry)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(checkin == null
                      ? 'Échéance enregistrement / check-in ⏰'
                      : 'Check-in avant le : ${DateFormat('dd/MM/yyyy HH:mm').format(checkin!)}'),
                  trailing: const Icon(Icons.alarm),
                  onTap: () async {
                    final d = await _pickDateTime(ctx, checkin);
                    if (d != null) setSt(() => checkin = d);
                  },
                ),
              TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût (€ : billets, carburant, péages...)')),
              TextField(controller: details, decoration: const InputDecoration(labelText: 'Détails (compagnie, immat, péages...)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                onSave(trip.copyWith(transports: [
                  ...trip.transports,
                  TransportLeg(
                    id: const Uuid().v4(),
                    mode: mode,
                    label: label.text.trim(),
                    departure: departure,
                    arrival: arrival,
                    cost: double.tryParse(cost.text.replaceAll(',', '.')) ?? 0,
                    fuelBudget: mode == TransportMode.voiture
                        ? double.tryParse(fuel.text.replaceAll(',', '.')) ?? 0
                        : 0,
                    details: details.text.trim(),
                    vehicle: mode == TransportMode.voiture
                        ? (vehicleChoice == 'Autre véhicule...' ? vehicleCtrl.text.trim() : vehicleChoice)
                        : null,
                    flightNumber: mode == TransportMode.avion && flight.text.trim().isNotEmpty ? flight.text.trim().toUpperCase() : null,
                    shipName: mode == TransportMode.ferry && ship.text.trim().isNotEmpty ? ship.text.trim() : null,
                    ticketNumbers: tickets.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
                    checkinDeadline: checkin,
                  ),
                ]));
                Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  /// Transfert payant (taxi, bus, navette bateau...) : dépense de catégorie Transfert avec pourboire.
  void _addTransfer(BuildContext context) {
    if (trip.participants.isEmpty) return;
    final label = TextEditingController();
    final amount = TextEditingController();
    final tip = TextEditingController();
    var payerId = trip.participants.first.id;
    var method = PaymentMethod.cb;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Transfert 🚕🚌⛴️'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: label, decoration: const InputDecoration(labelText: 'Libellé (ex: taxi aéroport)')),
            TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût (€)')),
            TextField(controller: tip, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pourboire (€) si applicable')),
            DropdownButtonFormField<String>(
              value: payerId,
              items: trip.participants.map((p) => DropdownMenuItem(value: p.id, child: Text('Payé par ${p.name}'))).toList(),
              onChanged: (v) => setSt(() => payerId = v!),
              decoration: const InputDecoration(labelText: 'Qui a payé ?'),
            ),
            DropdownButtonFormField<PaymentMethod>(
              value: method,
              items: PaymentMethod.values.map((m) => DropdownMenuItem(value: m, child: Text(paymentMethodLabel(m)))).toList(),
              onChanged: (v) => setSt(() => method = v!),
              decoration: const InputDecoration(labelText: 'Mode de paiement'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                final amt = double.tryParse(amount.text.replaceAll(',', '.')) ?? 0;
                if (label.text.trim().isNotEmpty && amt > 0) {
                  onSave(trip.copyWith(expenses: [
                    ...trip.expenses,
                    Expense(
                      id: const Uuid().v4(),
                      label: label.text.trim(),
                      amount: amt,
                      tip: double.tryParse(tip.text.replaceAll(',', '.')) ?? 0,
                      payerId: payerId,
                      method: method,
                      date: DateTime.now(),
                      category: 'Transfert',
                      beneficiaries: trip.participants.map((p) => p.id).toList(),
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

  void _addAccommodation(BuildContext context) {
    final name = TextEditingController();
    final addr = TextEditingController();
    final cost = TextEditingController();
    final tax = TextEditingController();
    final notes = TextEditingController();
    var sheets = false;
    var towels = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Hébergement 🏨'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Nom')),
              TextField(controller: addr, decoration: const InputDecoration(labelText: 'Adresse')),
              TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût total (€)')),
              TextField(controller: tax, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Taxe de séjour (€) si connue')),
              CheckboxListTile(value: sheets, onChanged: (v) => setSt(() => sheets = v!), title: const Text('Draps à prévoir')),
              CheckboxListTile(value: towels, onChanged: (v) => setSt(() => towels = v!), title: const Text('Serviettes à prévoir')),
              TextField(controller: notes, decoration: const InputDecoration(labelText: 'Autres indispensables...')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                onSave(trip.copyWith(accommodations: [
                  ...trip.accommodations,
                  Accommodation(
                    id: const Uuid().v4(),
                    name: name.text.trim(),
                    address: addr.text.trim(),
                    cost: double.tryParse(cost.text.replaceAll(',', '.')) ?? 0,
                    touristTax: double.tryParse(tax.text.replaceAll(',', '.')) ?? 0,
                    sheetsNeeded: sheets,
                    towelsNeeded: towels,
                    notes: notes.text.trim(),
                  ),
                ]));
                Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  void _addFood(BuildContext context) {
    final name = TextEditingController();
    final cost = TextEditingController();
    var brought = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Aliments & accessoires 🍎🎒'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Produit / accessoire')),
            TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût estimé (€) si acheté sur place')),
            CheckboxListTile(value: brought, onChanged: (v) => setSt(() => brought = v!), title: const Text('Emporté vers la destination')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                onSave(trip.copyWith(food: [
                  ...trip.food,
                  FoodItem(
                    id: const Uuid().v4(),
                    name: name.text.trim(),
                    brought: brought,
                    estimatedCost: double.tryParse(cost.text.replaceAll(',', '.')) ?? 0,
                  ),
                ]));
                Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  void _addReservation(BuildContext context) {
    final title = TextEditingController();
    final place = TextEditingController();
    final cost = TextEditingController();
    var booked = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Resto / spectacle / activité 🍽️🎭'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Titre')),
            TextField(controller: place, decoration: const InputDecoration(labelText: 'Lieu')),
            TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût (€)')),
            CheckboxListTile(value: booked, onChanged: (v) => setSt(() => booked = v!), title: const Text('Déjà réservé')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                onSave(trip.copyWith(reservations: [
                  ...trip.reservations,
                  Reservation(
                    id: const Uuid().v4(),
                    title: title.text.trim(),
                    place: place.text.trim(),
                    cost: double.tryParse(cost.text.replaceAll(',', '.')) ?? 0,
                    booked: booked,
                  ),
                ]));
                Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(String title, List<Widget> children, VoidCallback onAdd) => Card(
        margin: const EdgeInsets.only(bottom: 14),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                IconButton(icon: const Icon(Icons.add_circle, color: Colors.green), onPressed: onAdd),
              ]),
            ),
            ...children,
          ]),
        ),
      );

  String _legSubtitle(TransportLeg t) {
    final parts = <String>[];
    if (t.vehicle != null && t.vehicle!.isNotEmpty) parts.add('🚙 ${t.vehicle}');
    if (t.flightNumber != null) parts.add('✈️ vol ${t.flightNumber}');
    if (t.shipName != null) parts.add('⛴️ ${t.shipName}');
    if (t.ticketNumbers.isNotEmpty) parts.add('🎫 ${t.ticketNumbers.join(', ')}');
    if (t.duration != null) {
      final d = t.duration!;
      parts.add('⏱️ ${d.inHours}h${(d.inMinutes % 60).toString().padLeft(2, '0')}');
    }
    parts.add('${t.cost.toStringAsFixed(2)} €');
    if (t.fuelBudget > 0) parts.add('⛽ carburant sur place ~${t.fuelBudget.toStringAsFixed(2)} €');
    if (t.status != null && t.status!.isNotEmpty) {
      parts.add(t.cancelled ? '❌ annulé' : (t.delayMinutes != null && t.delayMinutes! >= 15 ? '⚠️ +${t.delayMinutes} min' : 'statut: ${t.status}'));
    }
    if (t.checkinDeadline != null) {
      final diff = t.checkinDeadline!.difference(DateTime.now());
      if (diff.inMinutes > 0) {
        parts.add('⏰ check-in dans ${diff.inDays > 0 ? '${diff.inDays}j ' : ''}${diff.inHours % 24}h${(diff.inMinutes % 60).toString().padLeft(2, '0')}');
      } else {
        parts.add('🚨 check-in dépassé');
      }
    }
    if (t.details != null && t.details!.isNotEmpty) parts.add(t.details!);
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final transportTotal = trip.transports.fold<double>(0, (s, e) => s + e.totalCost);
    final transfers = trip.expenses.where((e) => e.category == 'Transfert').toList();
    final transferTotal = transfers.fold<double>(0, (s, e) => s + e.total);
    final accomTotal = trip.accommodations.fold<double>(0, (s, e) => s + e.cost + e.touristTax);
    final resTotal = trip.reservations.fold<double>(0, (s, e) => s + e.cost);
    String nameOf(String id) =>
        trip.participants.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? '?';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card('🚗✈️⛴️ Transports & étapes (total: ${transportTotal.toStringAsFixed(2)} €)', [
          if (trip.transports.isEmpty) const ListTile(title: Text('Aucune étape ajoutée'))
          else ...trip.transports.map((t) => ListTile(
                leading: const Icon(Icons.route),
                title: Text('${transportModeLabel(t.mode)} — ${t.label}'),
                subtitle: Text(_legSubtitle(t)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => onSave(trip.copyWith(transports: trip.transports.where((x) => x.id != t.id).toList())),
                ),
              )),
        ], () => _addTransport(context)),
        _card('🚕🚌⛴️ Transferts (total: ${transferTotal.toStringAsFixed(2)} €)', [
          if (transfers.isEmpty) const ListTile(title: Text('Aucun transfert (taxi, bus, navette bateau...)'))
          else ...transfers.map((e) => ListTile(
                leading: const Icon(Icons.local_taxi),
                title: Text(e.label),
                subtitle: Text('${e.total.toStringAsFixed(2)} €${e.tip > 0 ? ' (dont pourboire ${e.tip.toStringAsFixed(2)} €)' : ''} • payé par ${nameOf(e.payerId)} • ${paymentMethodLabel(e.method)}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => onSave(trip.copyWith(expenses: trip.expenses.where((x) => x.id != e.id).toList())),
                ),
              )),
        ], () => _addTransfer(context)),
        _card('🏨 Hébergements (total: ${accomTotal.toStringAsFixed(2)} €)', [
          if (trip.accommodations.isEmpty) const ListTile(title: Text('Aucun hébergement ajouté'))
          else ...trip.accommodations.map((a) => ListTile(
                leading: const Icon(Icons.hotel),
                title: Text(a.name),
                subtitle: Text('${a.cost.toStringAsFixed(2)} € + taxe ${a.touristTax.toStringAsFixed(2)} €'
                    '${a.sheetsNeeded ? ' • draps à prévoir' : ''}${a.towelsNeeded ? ' • serviettes à prévoir' : ''}'
                    '${a.notes != null && a.notes!.isNotEmpty ? ' • ${a.notes}' : ''}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => onSave(trip.copyWith(accommodations: trip.accommodations.where((x) => x.id != a.id).toList())),
                ),
              )),
        ], () => _addAccommodation(context)),
        _card('🍎 Aliments emportés / à acheter', [
          if (trip.food.isEmpty) const ListTile(title: Text('Rien ajouté'))
          else ...trip.food.map((f) => ListTile(
                leading: Icon(f.brought ? Icons.backpack : Icons.shopping_cart),
                title: Text(f.name),
                subtitle: Text(f.brought ? 'Emporté' : 'Acheté sur place (~${(f.estimatedCost ?? 0).toStringAsFixed(2)} €)'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => onSave(trip.copyWith(food: trip.food.where((x) => x.id != f.id).toList())),
                ),
              )),
        ], () => _addFood(context)),
        _card('🎭 Réservations (total: ${resTotal.toStringAsFixed(2)} €)', [
          if (trip.reservations.isEmpty) const ListTile(title: Text('Aucune réservation'))
          else ...trip.reservations.map((r) => ListTile(
                leading: Icon(r.booked ? Icons.event_available : Icons.event_note),
                title: Text(r.title),
                subtitle: Text('${r.place ?? ''} • ${r.cost.toStringAsFixed(2)} € • ${r.booked ? 'réservé' : 'à réserver'}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => onSave(trip.copyWith(reservations: trip.reservations.where((x) => x.id != r.id).toList())),
                ),
              )),
        ], () => _addReservation(context)),
      ],
    );
  }
}
