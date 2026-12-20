import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../models.dart';
import '../../services.dart';

class BudgetTab extends StatelessWidget {
  final Trip trip;
  final void Function(Trip) onSave;
  const BudgetTab({super.key, required this.trip, required this.onSave});

  /// Gestion des paiements en plusieurs fois (échéancier) d'une dépense.
  void _managePayments(BuildContext context, Expense e) {
    final payments = e.payments
        .map((p) => Payment(id: p.id, amount: p.amount, date: p.date, method: p.method, paid: p.paid))
        .toList();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          Future<void> pickDate(int i) async {
            final d = await showDatePicker(
              context: ctx,
              initialDate: payments[i].date,
              firstDate: DateTime.now().subtract(const Duration(days: 365)),
              lastDate: DateTime.now().add(const Duration(days: 1825)),
            );
            if (d != null) setSt(() => payments[i].date = d);
          }

          void createSchedule() {
            final n = TextEditingController();
            showDialog(
              context: ctx,
              builder: (c2) => AlertDialog(
                title: const Text('Paiement en plusieurs fois 💳'),
                content: TextField(
                  controller: n,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nombre de paiements'),
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c2), child: const Text('Annuler')),
                  FilledButton(
                    onPressed: () {
                      final count = int.tryParse(n.text) ?? 0;
                      if (count >= 2) {
                        final each = e.total / count;
                        payments.clear();
                        for (var i = 0; i < count; i++) {
                          payments.add(Payment(
                            id: const Uuid().v4(),
                            amount: each,
                            date: DateTime.now().add(Duration(days: 30 * i)),
                            method: e.method,
                            paid: i == 0,
                          ));
                        }
                        setSt(() {});
                      }
                      Navigator.pop(c2);
                    },
                    child: const Text('Créer'),
                  ),
                ],
              ),
            );
          }

          return AlertDialog(
            title: Text('Échéancier : ${e.label}'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Total : ${e.total.toStringAsFixed(2)} € • payé : ${payments.where((p) => p.paid).fold<double>(0, (s, p) => s + p.amount).toStringAsFixed(2)} € • reste : ${(e.total - payments.where((p) => p.paid).fold<double>(0, (s, p) => s + p.amount)).toStringAsFixed(2)} €',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (payments.isEmpty)
                  const Text('Aucun échéancier. Créez-en un pour un paiement en plusieurs fois (resto, location...)')
                else
                  ...payments.asMap().entries.map((entry) {
                    final i = entry.key;
                    final p = entry.value;
                    return Card(
                      child: ListTile(
                        leading: Checkbox(
                          value: p.paid,
                          onChanged: (v) => setSt(() => p.paid = v ?? false),
                        ),
                        title: Text('${p.amount.toStringAsFixed(2)} € — ${paymentMethodLabel(p.method)}'),
                        subtitle: Text(DateFormat('dd/MM/yyyy').format(p.date)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(icon: const Icon(Icons.calendar_month), onPressed: () => pickDate(i)),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () => setSt(() => payments.removeAt(i)),
                          ),
                        ]),
                      ),
                    );
                  }),
                TextButton.icon(
                  onPressed: createSchedule,
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('Créer un paiement en N fois'),
                ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
              FilledButton(
                onPressed: () {
                  final updated = trip.expenses
                      .map((x) => x.id == e.id
                          ? Expense(
                              id: x.id, label: x.label, amount: x.amount, tip: x.tip,
                              payerId: x.payerId, method: x.method, date: x.date,
                              category: x.category, beneficiaries: x.beneficiaries,
                              payments: payments)
                          : x)
                      .toList();
                  onSave(trip.copyWith(expenses: updated));
                  Navigator.pop(ctx);
                },
                child: const Text('Enregistrer'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _addExpense(BuildContext context) {
    if (trip.participants.isEmpty) return;
    final label = TextEditingController();
    final amount = TextEditingController();
    final tip = TextEditingController();
    var payerId = trip.participants.first.id;
    var method = PaymentMethod.cb;
    var category = 'Autre';
    final selected = trip.participants.map((p) => p.id).toSet();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Nouvelle dépense 💶'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: label, decoration: const InputDecoration(labelText: 'Libellé (ex: essence, resto...)')),
              TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Montant (€)')),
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
              DropdownButtonFormField<String>(
                value: category,
                items: const ['Transport', 'Transfert', 'Hébergement', 'Nourriture', 'Loisirs', 'Autre']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setSt(() => category = v!),
                decoration: const InputDecoration(labelText: 'Catégorie'),
              ),
              const SizedBox(height: 8),
              const Text('Pour qui ? (tous par défaut)'),
              ...trip.participants.map((p) => CheckboxListTile(
                    dense: true,
                    value: selected.contains(p.id),
                    title: Text(p.name),
                    onChanged: (v) => setSt(() {
                      if (v == true) { selected.add(p.id); } else { selected.remove(p.id); }
                    }),
                  )),
            ]),
          ),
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
                      category: category,
                      beneficiaries: selected.toList(),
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
    final balance = computeBalance(trip);
    final byCat = <String, double>{};
    for (final e in trip.expenses) {
      byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
    }
    String nameOf(String id) =>
        trip.participants.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? '?';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text('💰 Total du séjour', style: Theme.of(context).textTheme.titleMedium),
              Text('${balance.totalExpenses.toStringAsFixed(2)} €',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
              const Divider(),
              ...byCat.entries.map((e) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.label_outline),
                    title: Text(e.key),
                    trailing: Text('${e.value.toStringAsFixed(2)} €'),
                  )),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('⚖️ Balance entre vous', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...trip.participants.map((p) {
                final b = balance.balance[p.id] ?? 0;
                return ListTile(
                  dense: true,
                  leading: Icon(b >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
                      color: b >= 0 ? Colors.green : Colors.redAccent),
                  title: Text(p.name),
                  subtitle: Text('payé ${ (balance.paid[p.id] ?? 0).toStringAsFixed(2)} € • part ${(balance.share[p.id] ?? 0).toStringAsFixed(2)} €'),
                  trailing: Text('${b >= 0 ? '+' : ''}${b.toStringAsFixed(2)} €',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: b >= 0 ? Colors.green : Colors.redAccent)),
                );
              }),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Un solde positif = on lui doit de l\'argent.',
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Text('🧾 Dépenses', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              if (trip.expenses.isEmpty)
                const ListTile(title: Text('Aucune dépense enregistrée'))
              else
                ...trip.expenses.map((e) => ListTile(
                      leading: const Icon(Icons.receipt_long),
                      title: Text(e.label),
                      subtitle: Text('${DateFormat('dd/MM').format(e.date)} • payé par ${nameOf(e.payerId)} • ${paymentMethodLabel(e.method)}${e.tip > 0 ? ' • pourboire ${e.tip.toStringAsFixed(2)} €' : ''}'
                          '${e.payments.isNotEmpty ? ' • réglé ${e.paidAmount.toStringAsFixed(2)}/${e.total.toStringAsFixed(2)} € (reste ${e.remainingAmount.toStringAsFixed(2)} €)' : ''}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('${e.total.toStringAsFixed(2)} €', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.payments_outlined, color: Colors.deepOrange),
                          tooltip: 'Paiement en plusieurs fois',
                          onPressed: () => _managePayments(context, e),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          onPressed: () => onSave(trip.copyWith(expenses: trip.expenses.where((x) => x.id != e.id).toList())),
                        ),
                      ]),
                    )),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () => _addExpense(context),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter une dépense'),
        ),
      ],
    );
  }
}
