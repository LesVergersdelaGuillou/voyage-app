import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentMethod { virement, cb, especes, cheque }

String paymentMethodLabel(PaymentMethod m) {
  switch (m) {
    case PaymentMethod.virement:
      return 'Virement';
    case PaymentMethod.cb:
      return 'Carte bancaire';
    case PaymentMethod.especes:
      return 'Espèces';
    case PaymentMethod.cheque:
      return 'Chèque';
  }
}

enum TransportMode { voiture, avion, train, ferry, bus, velo, autre }

String transportModeLabel(TransportMode m) {
  switch (m) {
    case TransportMode.voiture:
      return 'Voiture';
    case TransportMode.avion:
      return 'Avion';
    case TransportMode.train:
      return 'Train';
    case TransportMode.ferry:
      return 'Ferry';
    case TransportMode.bus:
      return 'Bus';
    case TransportMode.velo:
      return 'Vélo';
    case TransportMode.autre:
      return 'Autre';
  }
}

class Participant {
  final String id;
  final String name;
  final String? userId; // null pour un ami invité sans compte

  Participant({required this.id, required this.name, this.userId});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'userId': userId};

  factory Participant.fromMap(Map<String, dynamic> m) => Participant(
        id: m['id'] as String,
        name: m['name'] as String,
        userId: m['userId'] as String?,
      );
}

class TransportLeg {
  final String id;
  TransportMode mode;
  String label; // ex : "Paris → Londres"
  DateTime? departure;
  DateTime? arrival;
  double cost; // billets, carburant, péages...
  String? details;
  String? vehicle; // voiture utilisée (transport terrestre)
  String? flightNumber; // n° de vol (avion)
  String? shipName; // nom du navire (ferry)
  List<String> ticketNumbers; // n° billets avion / ferry
  DateTime? checkinDeadline; // enregistrement / check-in / embarquement
  String? status; // statut tracker : scheduled, active, landed, cancelled...
  int? delayMinutes; // retard constaté par le tracker
  bool cancelled;
  double fuelBudget; // carburant prévu sur place (ex: véhicule de location)

  TransportLeg({
    required this.id,
    this.mode = TransportMode.voiture,
    this.label = '',
    this.departure,
    this.arrival,
    this.cost = 0,
    this.details,
    this.vehicle,
    this.flightNumber,
    this.shipName,
    List<String>? ticketNumbers,
    this.checkinDeadline,
    this.status,
    this.delayMinutes,
    this.cancelled = false,
    this.fuelBudget = 0,
  }) : ticketNumbers = ticketNumbers ?? [];

  double get totalCost => cost + fuelBudget;

  Duration? get duration =>
      (departure != null && arrival != null) ? arrival!.difference(departure!) : null;

  Map<String, dynamic> toMap() => {
        'id': id,
        'mode': mode.name,
        'label': label,
        'departure': departure?.toIso8601String(),
        'arrival': arrival?.toIso8601String(),
        'cost': cost,
        'details': details,
        'vehicle': vehicle,
        'flightNumber': flightNumber,
        'shipName': shipName,
        'ticketNumbers': ticketNumbers,
        'checkinDeadline': checkinDeadline?.toIso8601String(),
        'status': status,
        'delayMinutes': delayMinutes,
        'cancelled': cancelled,
        'fuelBudget': fuelBudget,
      };

  factory TransportLeg.fromMap(Map<String, dynamic> m) => TransportLeg(
        id: m['id'] as String,
        mode: TransportMode.values.firstWhere((e) => e.name == m['mode'],
            orElse: () => TransportMode.autre),
        label: (m['label'] ?? '') as String,
        departure: m['departure'] != null
            ? DateTime.tryParse(m['departure'] as String)
            : null,
        arrival:
            m['arrival'] != null ? DateTime.tryParse(m['arrival'] as String) : null,
        cost: (m['cost'] ?? 0).toDouble(),
        details: m['details'] as String?,
        vehicle: m['vehicle'] as String?,
        flightNumber: m['flightNumber'] as String?,
        shipName: m['shipName'] as String?,
        ticketNumbers: (m['ticketNumbers'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        checkinDeadline: m['checkinDeadline'] != null
            ? DateTime.tryParse(m['checkinDeadline'] as String)
            : null,
        status: m['status'] as String?,
        delayMinutes: (m['delayMinutes'] as num?)?.toInt(),
        cancelled: (m['cancelled'] ?? false) as bool,
        fuelBudget: (m['fuelBudget'] ?? 0).toDouble(),
      );
}

class Accommodation {
  final String id;
  String name;
  String address;
  DateTime? checkIn;
  DateTime? checkOut;
  double cost;
  double touristTax; // taxe de séjour si connue
  bool sheetsNeeded;
  bool towelsNeeded;
  String? notes; // autres indispensables à prévoir

  Accommodation({
    required this.id,
    this.name = '',
    this.address = '',
    this.checkIn,
    this.checkOut,
    this.cost = 0,
    this.touristTax = 0,
    this.sheetsNeeded = false,
    this.towelsNeeded = false,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'address': address,
        'checkIn': checkIn?.toIso8601String(),
        'checkOut': checkOut?.toIso8601String(),
        'cost': cost,
        'touristTax': touristTax,
        'sheetsNeeded': sheetsNeeded,
        'towelsNeeded': towelsNeeded,
        'notes': notes,
      };

  factory Accommodation.fromMap(Map<String, dynamic> m) => Accommodation(
        id: m['id'] as String,
        name: (m['name'] ?? '') as String,
        address: (m['address'] ?? '') as String,
        checkIn:
            m['checkIn'] != null ? DateTime.tryParse(m['checkIn'] as String) : null,
        checkOut: m['checkOut'] != null
            ? DateTime.tryParse(m['checkOut'] as String)
            : null,
        cost: (m['cost'] ?? 0).toDouble(),
        touristTax: (m['touristTax'] ?? 0).toDouble(),
        sheetsNeeded: (m['sheetsNeeded'] ?? false) as bool,
        towelsNeeded: (m['towelsNeeded'] ?? false) as bool,
        notes: m['notes'] as String?,
      );
}

class FoodItem {
  final String id;
  String name;
  bool brought; // emporté vers la destination (sinon acheté sur place)
  double? estimatedCost;

  FoodItem(
      {required this.id, this.name = '', this.brought = true, this.estimatedCost});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'brought': brought,
        'estimatedCost': estimatedCost,
      };

  factory FoodItem.fromMap(Map<String, dynamic> m) => FoodItem(
        id: m['id'] as String,
        name: (m['name'] ?? '') as String,
        brought: (m['brought'] ?? true) as bool,
        estimatedCost: (m['estimatedCost'] as num?)?.toDouble(),
      );
}

class PackingItem {
  final String id;
  String label;
  String category; // vêtements, toilette, documents, accessoires...
  bool packed;
  String? ownerId; // participant qui emporte l'article (évite les doublons entre amis)
  double? weightGrams; // pour le pèse-bagages

  PackingItem({
    required this.id,
    this.label = '',
    this.category = 'Vêtements',
    this.packed = false,
    this.ownerId,
    this.weightGrams,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'category': category,
        'packed': packed,
        'ownerId': ownerId,
        'weightGrams': weightGrams,
      };

  factory PackingItem.fromMap(Map<String, dynamic> m) => PackingItem(
        id: m['id'] as String,
        label: (m['label'] ?? '') as String,
        category: (m['category'] ?? 'Vêtements') as String,
        packed: (m['packed'] ?? false) as bool,
        ownerId: m['ownerId'] as String?,
        weightGrams: (m['weightGrams'] as num?)?.toDouble(),
      );
}

class Reservation {
  final String id;
  String title; // resto, spectacle, activité...
  DateTime? date;
  String? place;
  double cost;
  bool booked;

  Reservation({
    required this.id,
    this.title = '',
    this.date,
    this.place,
    this.cost = 0,
    this.booked = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'date': date?.toIso8601String(),
        'place': place,
        'cost': cost,
        'booked': booked,
      };

  factory Reservation.fromMap(Map<String, dynamic> m) => Reservation(
        id: m['id'] as String,
        title: (m['title'] ?? '') as String,
        date: m['date'] != null ? DateTime.tryParse(m['date'] as String) : null,
        place: m['place'] as String?,
        cost: (m['cost'] ?? 0).toDouble(),
        booked: (m['booked'] ?? false) as bool,
      );
}

/// Un règlement (échéance) d'une dépense : permet les paiements en plusieurs fois.
class Payment {
  final String id;
  double amount;
  DateTime date;
  PaymentMethod method;
  bool paid;

  Payment({
    required this.id,
    this.amount = 0,
    required this.date,
    this.method = PaymentMethod.cb,
    this.paid = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'date': date.toIso8601String(),
        'method': method.name,
        'paid': paid,
      };

  factory Payment.fromMap(Map<String, dynamic> m) => Payment(
        id: m['id'] as String,
        amount: (m['amount'] ?? 0).toDouble(),
        date: m['date'] != null
            ? DateTime.tryParse(m['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        method: PaymentMethod.values.firstWhere((e) => e.name == m['method'],
            orElse: () => PaymentMethod.cb),
        paid: (m['paid'] ?? false) as bool,
      );
}

class Expense {
  final String id;
  String label;
  double amount;
  double tip; // pourboire éventuel (taxi, resto, guide...)
  String payerId; // participant qui a payé
  PaymentMethod method;
  DateTime date;
  String category; // transport, hébergement, nourriture, loisirs, transfert, autre
  List<String> beneficiaries; // ids des participants concernés
  List<Payment> payments; // échéancier (paiement en plusieurs fois)

  Expense({
    required this.id,
    this.label = '',
    this.amount = 0,
    this.tip = 0,
    required this.payerId,
    this.method = PaymentMethod.cb,
    required this.date,
    this.category = 'Autre',
    List<String>? beneficiaries,
    List<Payment>? payments,
  })  : beneficiaries = beneficiaries ?? [],
        payments = payments ?? [];

  double get total => amount + tip;

  /// Montant effectivement réglé (somme des échéances cochées "payé",
  /// ou la totalité si aucun échéancier n'est défini).
  double get paidAmount => payments.isEmpty
      ? total
      : payments.where((p) => p.paid).fold<double>(0, (s, p) => s + p.amount);

  double get remainingAmount => total - paidAmount;

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'amount': amount,
        'tip': tip,
        'payerId': payerId,
        'method': method.name,
        'date': date.toIso8601String(),
        'category': category,
        'beneficiaries': beneficiaries,
        'payments': payments.map((p) => p.toMap()).toList(),
      };

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'] as String,
        label: (m['label'] ?? '') as String,
        amount: (m['amount'] ?? 0).toDouble(),
        tip: (m['tip'] ?? 0).toDouble(),
        payerId: m['payerId'] as String,
        method: PaymentMethod.values.firstWhere((e) => e.name == m['method'],
            orElse: () => PaymentMethod.cb),
        date: m['date'] != null
            ? DateTime.tryParse(m['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        category: (m['category'] ?? 'Autre') as String,
        beneficiaries: (m['beneficiaries'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        payments: (m['payments'] as List<dynamic>?)
                ?.map((e) => Payment.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}

class ChecklistItem {
  final String id;
  String label;
  bool done;

  ChecklistItem({required this.id, this.label = '', this.done = false});

  Map<String, dynamic> toMap() => {'id': id, 'label': label, 'done': done};

  factory ChecklistItem.fromMap(Map<String, dynamic> m) => ChecklistItem(
        id: m['id'] as String,
        label: (m['label'] ?? '') as String,
        done: (m['done'] ?? false) as bool,
      );
}

class CustomField {
  final String id;
  String label;
  String value;

  CustomField({required this.id, this.label = '', this.value = ''});

  Map<String, dynamic> toMap() => {'id': id, 'label': label, 'value': value};

  factory CustomField.fromMap(Map<String, dynamic> m) => CustomField(
        id: m['id'] as String,
        label: (m['label'] ?? '') as String,
        value: (m['value'] ?? '') as String,
      );
}

class Trip {
  final String id;
  String name;
  String destination;
  DateTime? startDate;
  DateTime? endDate;
  String currency; // devise de la destination
  String? weatherLat;
  String? weatherLon;
  int cabinWeightKg; // poids autorisé en cabine
  int holdWeightKg; // poids autorisé en soute
  List<Participant> participants;
  List<TransportLeg> transports;
  List<Accommodation> accommodations;
  List<FoodItem> food;
  List<PackingItem> packing;
  List<Reservation> reservations;
  List<Expense> expenses;
  List<ChecklistItem> checklist; // "à ne pas oublier avant le départ"
  List<CustomField> customFields; // critères ajoutés par l'utilisateur
  List<String> memberUserIds; // comptes Firebase autorisés (synchro temps réel)
  DateTime updatedAt;

  Trip({
    required this.id,
    this.name = '',
    this.destination = '',
    this.startDate,
    this.endDate,
    this.currency = 'EUR',
    this.weatherLat,
    this.weatherLon,
    this.cabinWeightKg = 8,
    this.holdWeightKg = 23,
    List<Participant>? participants,
    List<TransportLeg>? transports,
    List<Accommodation>? accommodations,
    List<FoodItem>? food,
    List<PackingItem>? packing,
    List<Reservation>? reservations,
    List<Expense>? expenses,
    List<ChecklistItem>? checklist,
    List<CustomField>? customFields,
    List<String>? memberUserIds,
    DateTime? updatedAt,
  })  : participants = participants ?? [],
        transports = transports ?? [],
        accommodations = accommodations ?? [],
        food = food ?? [],
        packing = packing ?? [],
        reservations = reservations ?? [],
        expenses = expenses ?? [],
        checklist = checklist ?? [],
        customFields = customFields ?? [],
        memberUserIds = memberUserIds ?? [],
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'name': name,
        'destination': destination,
        'startDate': startDate?.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'currency': currency,
        'weatherLat': weatherLat,
        'weatherLon': weatherLon,
        'cabinWeightKg': cabinWeightKg,
        'holdWeightKg': holdWeightKg,
        'participants': participants.map((e) => e.toMap()).toList(),
        'transports': transports.map((e) => e.toMap()).toList(),
        'accommodations': accommodations.map((e) => e.toMap()).toList(),
        'food': food.map((e) => e.toMap()).toList(),
        'packing': packing.map((e) => e.toMap()).toList(),
        'reservations': reservations.map((e) => e.toMap()).toList(),
        'expenses': expenses.map((e) => e.toMap()).toList(),
        'checklist': checklist.map((e) => e.toMap()).toList(),
        'customFields': customFields.map((e) => e.toMap()).toList(),
        'memberUserIds': memberUserIds,
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory Trip.fromMap(String id, Map<String, dynamic> m) => Trip(
        id: id,
        name: (m['name'] ?? '') as String,
        destination: (m['destination'] ?? '') as String,
        startDate: m['startDate'] != null
            ? DateTime.tryParse(m['startDate'] as String)
            : null,
        endDate:
            m['endDate'] != null ? DateTime.tryParse(m['endDate'] as String) : null,
        currency: (m['currency'] ?? 'EUR') as String,
        weatherLat: m['weatherLat'] as String?,
        weatherLon: m['weatherLon'] as String?,
        cabinWeightKg: (m['cabinWeightKg'] ?? 8) as int,
        holdWeightKg: (m['holdWeightKg'] ?? 23) as int,
        participants: (m['participants'] as List<dynamic>?)
                ?.map((e) => Participant.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        transports: (m['transports'] as List<dynamic>?)
                ?.map((e) => TransportLeg.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        accommodations: (m['accommodations'] as List<dynamic>?)
                ?.map((e) => Accommodation.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        food: (m['food'] as List<dynamic>?)
                ?.map((e) => FoodItem.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        packing: (m['packing'] as List<dynamic>?)
                ?.map((e) => PackingItem.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        reservations: (m['reservations'] as List<dynamic>?)
                ?.map((e) => Reservation.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        expenses: (m['expenses'] as List<dynamic>?)
                ?.map((e) => Expense.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        checklist: (m['checklist'] as List<dynamic>?)
                ?.map((e) => ChecklistItem.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        customFields: (m['customFields'] as List<dynamic>?)
                ?.map((e) => CustomField.fromMap(e as Map<String, dynamic>))
                .toList() ??
            [],
        memberUserIds: (m['memberUserIds'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        updatedAt: m['updatedAt'] is Timestamp
            ? (m['updatedAt'] as Timestamp).toDate()
            : DateTime.now(),
      );

  Trip copyWith({
    String? name,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    String? currency,
    String? weatherLat,
    String? weatherLon,
    int? cabinWeightKg,
    int? holdWeightKg,
    List<Participant>? participants,
    List<TransportLeg>? transports,
    List<Accommodation>? accommodations,
    List<FoodItem>? food,
    List<PackingItem>? packing,
    List<Reservation>? reservations,
    List<Expense>? expenses,
    List<ChecklistItem>? checklist,
    List<CustomField>? customFields,
    List<String>? memberUserIds,
  }) {
    return Trip(
      id: id,
      name: name ?? this.name,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      currency: currency ?? this.currency,
      weatherLat: weatherLat ?? this.weatherLat,
      weatherLon: weatherLon ?? this.weatherLon,
      cabinWeightKg: cabinWeightKg ?? this.cabinWeightKg,
      holdWeightKg: holdWeightKg ?? this.holdWeightKg,
      participants: participants ?? this.participants,
      transports: transports ?? this.transports,
      accommodations: accommodations ?? this.accommodations,
      food: food ?? this.food,
      packing: packing ?? this.packing,
      reservations: reservations ?? this.reservations,
      expenses: expenses ?? this.expenses,
      checklist: checklist ?? this.checklist,
      customFields: customFields ?? this.customFields,
      memberUserIds: memberUserIds ?? this.memberUserIds,
      updatedAt: DateTime.now(),
    );
  }
}

/// Calcul de la balance entre participants.
/// Retourne pour chaque participant : total payé, part due, et solde (positif = on lui doit).
class BalanceResult {
  final Map<String, double> paid;
  final Map<String, double> share;
  final Map<String, double> balance;

  BalanceResult(this.paid, this.share, this.balance);

  double totalExpenses;

  BalanceResult._(this.paid, this.share, this.balance, this.totalExpenses);
}

BalanceResult computeBalance(Trip trip) {
  final paid = <String, double>{};
  final share = <String, double>{};
  double total = 0;

  for (final p in trip.participants) {
    paid[p.id] = 0;
    share[p.id] = 0;
  }

  for (final e in trip.expenses) {
    total += e.total;
    paid[e.payerId] = (paid[e.payerId] ?? 0) + e.paidAmount;
    final beneficiaries =
        e.beneficiaries.isEmpty ? trip.participants.map((p) => p.id).toList() : e.beneficiaries;
    if (beneficiaries.isEmpty) continue;
    final perPerson = e.total / beneficiaries.length;
    for (final b in beneficiaries) {
      share[b] = (share[b] ?? 0) + perPerson;
    }
  }

  final balance = <String, double>{};
  for (final p in trip.participants) {
    balance[p.id] = (paid[p.id] ?? 0) - (share[p.id] ?? 0);
  }

  return BalanceResult._(paid, share, balance, total);
}
