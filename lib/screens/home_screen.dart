import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';
import '../services.dart';
import '../theme.dart';
import 'trip_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshFlightStatuses();
    _refreshTimer = Timer.periodic(const Duration(minutes: 15), (_) => _refreshFlightStatuses());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  /// Interroge le tracker de vols pour chaque étape avion et met à jour le statut.
  Future<void> _refreshFlightStatuses() async {
    if (!FlightStatusService.isConfigured) return;
    final userId = AuthService().currentUser?.uid;
    if (userId == null) return;
    final service = TripService();
    final snap = await service.watchMyTrips(userId).first;
    for (final trip in snap) {
      var changed = false;
      final legs = trip.transports.map((leg) {
        if (leg.mode == TransportMode.avion &&
            leg.flightNumber != null &&
            leg.departure != null &&
            !leg.cancelled) {
          changed = true;
          return leg;
        }
        return leg;
      }).toList();
      if (!changed) continue;
      final updated = <TransportLeg>[];
      for (final leg in legs) {
        if (leg.mode == TransportMode.avion &&
            leg.flightNumber != null &&
            leg.departure != null &&
            !leg.cancelled) {
          final info = await FlightStatusService()
              .fetchFlight(leg.flightNumber!, leg.departure!);
          if (info != null) {
            updated.add(TransportLeg(
              id: leg.id, mode: leg.mode, label: leg.label,
              departure: leg.departure, arrival: leg.arrival, cost: leg.cost,
              details: leg.details, vehicle: leg.vehicle,
              flightNumber: leg.flightNumber, shipName: leg.shipName,
              ticketNumbers: leg.ticketNumbers,
              checkinDeadline: leg.checkinDeadline,
              status: info['status'] as String,
              delayMinutes: info['delayMinutes'] as int,
              cancelled: info['cancelled'] as bool,
            ));
            continue;
          }
        }
        updated.add(leg);
      }
      await service.updateTrip(trip.copyWith(transports: updated));
    }
  }

  Future<void> _createTrip(BuildContext context, String userId) async {
    final name = TextEditingController();
    final dest = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau voyage ✈️'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nom du voyage')),
            TextField(
                controller: dest,
                decoration: const InputDecoration(labelText: 'Destination')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Créer')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      final trip = Trip(
        id: const Uuid().v4(),
        name: name.text.trim(),
        destination: dest.text.trim(),
        participants: [Participant(id: const Uuid().v4(), name: 'Moi', userId: userId)],
      );
      await TripService().createTrip(trip, userId);
    }
  }

  Future<void> _share(BuildContext context, Trip trip) async {
    final email = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Partager avec Pascal 🤝'),
        content: TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: "Email du compte de l'autre personne"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Partager')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await TripService().shareTripWithUser(trip.id, email.text.trim());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Voyage partagé ! Synchro en temps réel activée.')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = AuthService().currentUser!.uid;
    return Scaffold(
      body: AegeanBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Mes voyages 🌍',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                    if (FlightStatusService.isConfigured)
                      IconButton(
                        tooltip: 'Actualiser les statuts de vol',
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        onPressed: _refreshFlightStatuses,
                      ),
                    IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white),
                      onPressed: () => AuthService().signOut(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Trip>>(
                  stream: TripService().watchMyTrips(userId),
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final trips = snap.data!;
                    final alerts = trips.expand(alertsFor).toList();
                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: trips.length + (alerts.isEmpty ? 0 : 1) + (trips.isEmpty ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (alerts.isNotEmpty && i == 0) {
                          return Card(
                            color: Colors.red.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('🚨 Alertes en cours',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.redAccent,
                                          fontSize: 16)),
                                  ...alerts.map((a) => Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(a),
                                      )),
                                ],
                              ),
                            ),
                          );
                        }
                        final idx = trips.isEmpty ? i : i - (alerts.isEmpty ? 0 : 1);
                        if (trips.isEmpty) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🏝️', style: TextStyle(fontSize: 56)),
                              const SizedBox(height: 8),
                              Text('Aucun voyage pour le moment',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
                              const SizedBox(height: 4),
                              Text('Appuyez sur + pour préparer vos prochaines vacances',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70)),
                            ],
                          );
                        }
                        final t = trips[idx];
                        final dates = t.startDate != null
                            ? '${DateFormat('dd/MM').format(t.startDate!)} → ${t.endDate != null ? DateFormat('dd/MM/yyyy').format(t.endDate!) : '?'}'
                            : 'Dates à définir';
                        final tripAlerts = alertsFor(t);
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              radius: 28,
                              backgroundColor: tripAlerts.isNotEmpty ? Colors.redAccent : AppTheme.sea,
                              child: Text(tripAlerts.isNotEmpty ? '🚨' : '🏝️',
                                  style: const TextStyle(fontSize: 28)),
                            ),
                            title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
                            subtitle: Text('📍 ${t.destination}   📅 $dates'),
                            trailing: IconButton(
                              icon: const Icon(Icons.share, color: AppTheme.santorini, size: 28),
                              onPressed: () => _share(context, t),
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TripScreen(tripId: t.id)),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createTrip(context, userId),
        icon: const Icon(Icons.add, size: 28),
        label: const Text('Nouveau voyage', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
