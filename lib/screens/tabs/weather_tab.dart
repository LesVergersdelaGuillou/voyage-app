import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models.dart';
import '../../services.dart';

class WeatherTab extends StatefulWidget {
  final Trip trip;
  final void Function(Trip) onSave;
  const WeatherTab({super.key, required this.trip, required this.onSave});

  @override
  State<WeatherTab> createState() => _WeatherTabState();
}

class _WeatherTabState extends State<WeatherTab> {
  List<Map<String, dynamic>>? _forecast;
  double? _rate;
  String? _error;
  bool _loading = false;
  DateTime? _updatedAt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var t = widget.trip;
      // Géocodage automatique si la destination n'a pas encore de coordonnées.
      if ((t.weatherLat == null || t.weatherLon == null) && t.destination.isNotEmpty) {
        final geo = await WeatherService().geocode(t.destination);
        if (geo != null) {
          widget.onSave(t.copyWith(
            weatherLat: geo['lat'].toString(),
            weatherLon: geo['lon'].toString(),
          ));
          t = widget.trip.copyWith(
            weatherLat: geo['lat'].toString(),
            weatherLon: geo['lon'].toString(),
          );
        }
      }
      if (t.weatherLat != null && t.weatherLon != null && t.startDate != null && t.endDate != null) {
        // Prévisions sur TOUTE la durée du séjour (API limitée à 16 jours glissants).
        final end = t.endDate!.isAfter(t.startDate!.add(const Duration(days: 15)))
            ? t.startDate!.add(const Duration(days: 15))
            : t.endDate!;
        _forecast = await WeatherService().forecast(
          double.parse(t.weatherLat!), double.parse(t.weatherLon!), t.startDate!, end);
        _updatedAt = DateTime.now();
      } else {
        _error = 'Définissez d\'abord la destination et les dates dans l\'onglet Prépa ☝️';
      }
      _rate = await CurrencyService.rateTo(t.currency);
    } catch (e) {
      _error = 'Météo indisponible pour le moment.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _clothingAdvice(double tMin, double tMax, double rain) {
    final parts = <String>[];
    if (tMax <= 10) parts.add('manteau chaud 🧥, bonnet et gants');
    if (tMax <= 18) parts.add('pull ou sweat chaud 🧶');
    if (tMax > 18 && tMax <= 25) parts.add('t-shirts et un léger pull pour le soir 👕');
    if (tMax > 25) parts.add('vêtements légers, short, casquette 🩳🧢');
    if (tMin <= 12) parts.add('un pantalon chaud pour le soir');
    if (rain >= 40) parts.add('un imperméable ou parapluie ☔');
    if (tMax >= 28) parts.add('crème solaire et gourde ☀️');
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text('💱 Devise : ${t.currency}', style: Theme.of(context).textTheme.titleMedium),
              if (_rate != null)
                Text('1 EUR = ${_rate!.toStringAsFixed(3)} ${t.currency} (taux du jour)')
              else if (t.currency != 'EUR')
                const Text('Taux de change indisponible (hors ligne ?)'),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('🌤️ Météo à ${t.destination}', style: Theme.of(context).textTheme.titleMedium)),
                IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
              ]),
              if (_updatedAt != null)
                Text('Prévisions du séjour • mises à jour le ${DateFormat('dd/MM/yyyy à HH:mm').format(_updatedAt!)} — rafraîchies à chaque ouverture et affinées à l\'approche du départ',
                    style: const TextStyle(fontSize: 11, color: Colors.black54)),
              if (_loading)
                const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
              else if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.redAccent))
              else if (_forecast != null)
                ...[
                  ..._forecast!.map((d) {
                    final date = DateTime.parse(d['date'] as String);
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.wb_sunny, color: Colors.orange),
                      title: Text(DateFormat('EEE dd/MM', 'fr').format(date)),
                      subtitle: Text(WeatherService.weatherLabel(d['code'] as int)),
                      trailing: Text('${(d['tMin'] as double).toStringAsFixed(0)}° / ${(d['tMax'] as double).toStringAsFixed(0)}° • 🌧️ ${(d['rain'] as double).toStringAsFixed(0)}%'),
                    );
                  }),
                ],
              if (_forecast != null && _forecast!.isNotEmpty) ...[
                const Divider(),
                Text('👕 Conseil vêtements : ${_clothingAdvice(
                  (_forecast!.map((d) => d['tMin'] as double).reduce((a, b) => a < b ? a : b)),
                  (_forecast!.map((d) => d['tMax'] as double).reduce((a, b) => a > b ? a : b)),
                  (_forecast!.map((d) => d['rain'] as double).reduce((a, b) => a > b ? a : b)),
                )}'),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}
