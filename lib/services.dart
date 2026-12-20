import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authState => _auth.authStateChanges();

  Future<UserCredential> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<UserCredential> signUp(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> signOut() => _auth.signOut();
}

class TripService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('trips');

  /// Voyages visibles par l'utilisateur connecté (membre autorisé).
  Stream<List<Trip>> watchMyTrips(String userId) {
    return _col
        .where('memberUserIds', arrayContains: userId)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => Trip.fromMap(d.id, d.data()))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));
  }

  Stream<Trip> watchTrip(String tripId) {
    return _col.doc(tripId).snapshots().map((d) => Trip.fromMap(d.id, d.data()!));
  }

  Future<String> createTrip(Trip trip, String userId) async {
    final doc = await _col.add(trip.copyWith(memberUserIds: [userId]).toMap());
    return doc.id;
  }

  /// Ajoute un compte (ex : Pascal) pour partager le voyage en temps réel.
  Future<void> shareTripWithUser(String tripId, String email) async {
    final q = await _db
        .collection('users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    if (q.docs.isEmpty) {
      throw Exception('Aucun compte trouvé pour $email');
    }
    final uid = q.docs.first.id;
    await _col.doc(tripId).update({
      'memberUserIds': FieldValue.arrayUnion([uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateTrip(Trip trip) async {
    await _col.doc(trip.id).set(
          trip.copyWith().toMap(),
          SetOptions(merge: true),
        );
  }

  Future<void> deleteTrip(String tripId) => _col.doc(tripId).delete();

  Future<void> registerUserProfile(String uid, String email) =>
      _db.collection('users').doc(uid).set({'email': email});
}

/// Suggestion d'adresse normalisée (adresse complète avec code postal + commune)
/// via Nominatim / OpenStreetMap.
class AddressSuggestion {
  final String label; // adresse normalisée affichée
  final double lat;
  final double lon;
  AddressSuggestion(this.label, this.lat, this.lon);
}

Future<List<AddressSuggestion>> searchAddress(String query) async {
  if (query.trim().length < 3) return [];
  try {
    final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&addressdetails=1&accept-language=fr&limit=6&q=${Uri.encodeComponent(query)}');
    final res = await http.get(uri, headers: {'User-Agent': 'voyage-app/1.0 (usage perso)'});
    if (res.statusCode != 200) return [];
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => AddressSuggestion(
              (e['display_name'] ?? '').toString(),
              double.tryParse(e['lat']?.toString() ?? '') ?? 0,
              double.tryParse(e['lon']?.toString() ?? '') ?? 0,
            ))
        .toList();
  } catch (_) {
    return [];
  }
}

/// Météo via Open-Meteo (gratuit, sans clé API).
class WeatherService {
  static const _geo = 'https://geocoding-api.open-meteo.com/v1/search';
  static const _forecast =
      'https://api.open-meteo.com/v1/forecast?daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,weathercode&timezone=auto';

  Future<Map<String, double>?> geocode(String city) async {
    final uri = Uri.parse('$_geo?name=$city&count=1&language=fr&format=json');
    final res = await http.get(uri);
    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>?;
    if (results == null || results.isEmpty) return null;
    final r = results.first as Map<String, dynamic>;
    return {
      'lat': (r['latitude'] as num).toDouble(),
      'lon': (r['longitude'] as num).toDouble(),
    };
  }

  Future<List<Map<String, dynamic>>> forecast(
      double lat, double lon, DateTime start, DateTime end) async {
    final uri = Uri.parse(
        '$_forecast&latitude=$lat&longitude=$lon&start_date=${_fmt(start)}&end_date=${_fmt(end)}');
    final res = await http.get(uri);
    if (res.statusCode != 200) return [];
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final daily = data['daily'] as Map<String, dynamic>;
    final times = (daily['time'] as List).cast<String>();
    final tMax = (daily['temperature_2m_max'] as List).cast<num>();
    final tMin = (daily['temperature_2m_min'] as List).cast<num>();
    final rain = (daily['precipitation_probability_max'] as List).cast<num>();
    final codes = (daily['weathercode'] as List).cast<num>();
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < times.length; i++) {
      out.add({
        'date': times[i],
        'tMax': tMax[i].toDouble(),
        'tMin': tMin[i].toDouble(),
        'rain': rain[i].toDouble(),
        'code': codes[i].toInt(),
      });
    }
    return out;
  }

  static String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String weatherLabel(int code) {
    if (code == 0) return 'Ensoleillé ☀️';
    if (code <= 3) return 'Nuages épars ⛅';
    if (code <= 48) return 'Brouillard 🌫️';
    if (code <= 67) return 'Pluie 🌧️';
    if (code <= 77) return 'Neige 🌨️';
    if (code <= 82) return 'Averses 🌦️';
    if (code <= 86) return 'Neige 🌨️';
    return 'Orages ⛈️';
  }
}

/// Suivi des vols via AviationStack (clé gratuite à définir :
/// flutter run --dart-define=AVIATIONSTACK_KEY=xxxx
/// ou flutter build apk --dart-define=AVIATIONSTACK_KEY=xxxx).
/// Sans clé, l'app affiche simplement le statut saisi manuellement.
class FlightStatusService {
  static const String apiKey =
      String.fromEnvironment('AVIATIONSTACK_KEY', defaultValue: '');

  static bool get isConfigured => apiKey.isNotEmpty;

  /// Retourne {status, delayMinutes, cancelled} pour un n° de vol IATA à une date.
  Future<Map<String, dynamic>?> fetchFlight(String flightNumber, DateTime date) async {
    if (!isConfigured) return null;
    try {
      final d =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final uri = Uri.parse(
          'http://api.aviationstack.com/v1/flights?flight_iata=$flightNumber&flight_date=$d&access_key=$apiKey');
      final res = await http.get(uri);
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final list = data['data'] as List<dynamic>?;
      if (list == null || list.isEmpty) return null;
      final f = list.first as Map<String, dynamic>;
      final status = (f['flight_status'] ?? '').toString();
      final depDelay = (f['departure'] as Map<String, dynamic>?)?['delay'];
      final arrDelay = (f['arrival'] as Map<String, dynamic>?)?['delay'];
      final delay = [depDelay, arrDelay]
          .whereType<num>()
          .fold<int>(0, (a, b) => a > b.toInt() ? a : b.toInt());
      return {
        'status': status,
        'delayMinutes': delay,
        'cancelled': status == 'cancelled',
      };
    } catch (_) {
      return null;
    }
  }
}

/// Alertes affichées en page d'accueil (retards, annulations, check-in imminent).
List<String> alertsFor(Trip t) {
  final alerts = <String>[];
  for (final leg in t.transports) {
    final name = leg.label.isNotEmpty ? leg.label : transportModeLabel(leg.mode);
    if (leg.cancelled || leg.status == 'cancelled') {
      alerts.add('❌ ${t.name} : $name ANNULÉ${leg.flightNumber != null ? ' (vol ${leg.flightNumber})' : ''}');
    } else if ((leg.delayMinutes ?? 0) >= 15) {
      alerts.add('⚠️ ${t.name} : retard de ${leg.delayMinutes} min sur $name${leg.flightNumber != null ? ' (vol ${leg.flightNumber})' : ''}');
    }
    if (leg.checkinDeadline != null) {
      final diff = leg.checkinDeadline!.difference(DateTime.now());
      if (diff.inMinutes <= 0) {
        alerts.add('🚨 ${t.name} : échéance d\'enregistrement dépassée pour $name !');
      } else if (diff.inHours <= 24) {
        alerts.add('⏰ ${t.name} : enregistrement/check-in pour $name dans ${diff.inHours}h${(diff.inMinutes % 60).toString().padLeft(2, '0')}');
      }
    }
  }
  return alerts;
}

/// Taux de change via l'API gratuite open.er-api.com (base EUR).
class CurrencyService {
  static Future<double?> rateTo(String currency) async {
    if (currency == 'EUR') return 1;
    try {
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/EUR'));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final rates = data['rates'] as Map<String, dynamic>;
      final r = rates[currency];
      return r == null ? null : (r as num).toDouble();
    } catch (_) {
      return null;
    }
  }
}
