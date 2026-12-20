import 'package:flutter/material.dart';

import '../models.dart';
import '../services.dart';
import '../theme.dart';
import 'tabs/overview_tab.dart';
import 'tabs/logistics_tab.dart';
import 'tabs/packing_tab.dart';
import 'tabs/budget_tab.dart';
import 'tabs/weather_tab.dart';

class TripScreen extends StatelessWidget {
  final String tripId;
  const TripScreen({super.key, required this.tripId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Trip>(
      stream: TripService().watchTrip(tripId),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final trip = snap.data!;
        void save(Trip updated) => TripService().updateTrip(updated);

        return DefaultTabController(
          length: 5,
          child: Scaffold(
            body: SunsetBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Column(
                        children: [
                          Text(trip.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)),
                          if (trip.destination.isNotEmpty)
                            Text('📍 ${trip.destination}',
                                style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TabBar(
                      isScrollable: true,
                      indicatorColor: Colors.white,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white60,
                      tabs: const [
                        Tab(icon: Icon(Icons.checklist), text: 'Prépa'),
                        Tab(icon: Icon(Icons.route), text: 'Trajet'),
                        Tab(icon: Icon(Icons.luggage), text: 'Bagages'),
                        Tab(icon: Icon(Icons.account_balance_wallet), text: 'Budget'),
                        Tab(icon: Icon(Icons.wb_sunny), text: 'Météo'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          OverviewTab(trip: trip, onSave: save),
                          LogisticsTab(trip: trip, onSave: save),
                          PackingTab(trip: trip, onSave: save),
                          BudgetTab(trip: trip, onSave: save),
                          WeatherTab(trip: trip, onSave: save),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
