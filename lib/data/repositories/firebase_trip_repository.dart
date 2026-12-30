import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/published_trip.dart';
import '../../domain/repositories/trip_repository.dart';

class FirebaseTripRepository implements TripRepository {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  FirebaseTripRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  DateTime parseTripDate(String date, String time) {
    final dateParts = date.split('/');
    final timeParts = time.split(':');

    if (dateParts.length != 3 || timeParts.length != 2) {
      throw StateError('Date ou heure invalide');
    }

    final day = int.tryParse(dateParts[0]);
    final month = int.tryParse(dateParts[1]);
    final year = int.tryParse(dateParts[2]);
    final hour = int.tryParse(timeParts[0]);
    final minute = int.tryParse(timeParts[1]);

    if (day == null ||
        month == null ||
        year == null ||
        hour == null ||
        minute == null) {
      throw StateError('Date ou heure invalide');
    }

    final result = DateTime(year, month, day, hour, minute);

    if (result.year != year ||
        result.month != month ||
        result.day != day ||
        result.hour != hour ||
        result.minute != minute) {
      throw StateError('Date ou heure invalide');
    }

    return result;
  }

  @override
  Future<List<PublishedTrip>> getTrips() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) return [];

    final snapshot = await _db
        .collection('trips')
        .orderBy('createdAt', descending: true)
        .get();

    if (_auth.currentUser?.uid != uid) {
      return [];
    }

    return snapshot.docs.map((doc) {
      final data = doc.data();

      final trip = PublishedTrip(
        id: doc.id,
        driverId: data['driverId'] as String?,
        driverName: data['driverName'] as String?,
        departure: data['departure'] as String,
        destination: data['destination'] as String,
        date: data['date'] as String,
        time: data['time'] as String,
        places: (data['places'] as num).toInt(),
        price: (data['price'] as num).toDouble(),
        nonSmoker: data['nonSmoker'] == true,
        animals: data['animals'] == true,
        luggage: data['luggage'] == true,
        status: data['status'] as String? ?? 'published',
        departureAt: (data['departureAt'] as Timestamp?)?.toDate(),
        completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      );

      trip.reservedPlaces = (data['reservedPlaces'] as num?)?.toInt() ?? 0;

      return trip;
    }).toList();
  }

  void validateTrip({
    required String departure,
    required String destination,
    required int places,
    required double price,
    required DateTime departureAt,
  }) {
    if (departure.trim().isEmpty || destination.trim().isEmpty) {
      throw StateError('Veuillez renseigner les villes');
    }

    if (departure.trim().length > 100 || destination.trim().length > 100) {
      throw StateError('Nom de ville trop long');
    }

    if (departure.trim().toLowerCase() == destination.trim().toLowerCase()) {
      throw StateError('Le départ et la destination doivent être différents');
    }

    if (places < 1 || places > 8) {
      throw StateError('Nombre de places invalide');
    }

    if (!price.isFinite || price <= 0 || price >= 1000000) {
      throw StateError('Prix invalide');
    }

    if (!departureAt.isAfter(DateTime.now())) {
      throw StateError('La date du trajet doit être dans le futur');
    }
  }

  @override
  Future<void> addTrip(PublishedTrip trip) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Utilisateur non connecté');
    }

    final departureAt = parseTripDate(trip.date, trip.time);

    validateTrip(
      departure: trip.departure,
      destination: trip.destination,
      places: trip.places,
      price: trip.price,
      departureAt: departureAt,
    );

    final userDoc = await _db.collection('users').doc(user.uid).get();

    final preferences = userDoc.data();

    if (_auth.currentUser?.uid != user.uid) {
      throw StateError('Session utilisateur modifiée');
    }

    await _db.collection('trips').add({
      'driverId': user.uid,
      'driverName': user.displayName ?? 'Conducteur',
      'departure': trip.departure.trim(),
      'destination': trip.destination.trim(),
      'date': trip.date,
      'time': trip.time,
      'places': trip.places,
      'price': trip.price,
      'nonSmoker': preferences?['smoking'] == false,
      'animals': preferences?['animals'] == true,
      'luggage': preferences?['luggage'] == true,
      'reservedPlaces': 0,
      'status': 'published',
      'departureAt': Timestamp.fromDate(departureAt),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateTrip(
    PublishedTrip trip, {
    required String departure,
    required String destination,
    required String date,
    required String time,
    required int places,
    required double price,
  }) async {
    final user = _auth.currentUser;

    if (user == null || trip.id == null || trip.driverId != user.uid) {
      throw StateError('Modification non autorisée');
    }

    if (trip.isCompleted) {
      throw StateError('Impossible de modifier un trajet terminé');
    }

    final departureAt = parseTripDate(date, time);

    validateTrip(
      departure: departure,
      destination: destination,
      places: places,
      price: price,
      departureAt: departureAt,
    );

    final tripRef = _db.collection('trips').doc(trip.id!);

    await _db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(tripRef);

      if (!snapshot.exists) {
        throw StateError('Ce trajet n’existe plus');
      }

      final data = snapshot.data()!;

      if (data['driverId'] != user.uid) {
        throw StateError('Modification non autorisée');
      }

      if (data['status'] == 'completed') {
        throw StateError('Ce trajet est déjà terminé');
      }

      final reservedPlaces = (data['reservedPlaces'] as num?)?.toInt() ?? 0;

      if (reservedPlaces != 0) {
        throw StateError(
          'Impossible de modifier un trajet avec '
          'des réservations actives',
        );
      }

      transaction.update(tripRef, {
        'departure': departure.trim(),
        'destination': destination.trim(),
        'date': '${departureAt.day}/${departureAt.month}/${departureAt.year}',
        'time':
            '${departureAt.hour.toString().padLeft(2, '0')}:${departureAt.minute.toString().padLeft(2, '0')}',
        'places': places,
        'price': price,
        'departureAt': Timestamp.fromDate(departureAt),
      });
    });
  }

  @override
  Future<void> completeTrip(PublishedTrip trip) async {
    final user = _auth.currentUser;

    if (user == null || trip.id == null || trip.driverId != user.uid) {
      throw StateError('Action non autorisée');
    }

    final tripRef = _db.collection('trips').doc(trip.id!);

    await _db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(tripRef);

      if (!snapshot.exists) {
        throw StateError('Ce trajet n’existe plus');
      }

      final data = snapshot.data()!;

      if (data['driverId'] != user.uid) {
        throw StateError('Action non autorisée');
      }

      if (data['status'] == 'completed') {
        throw StateError('Ce trajet est déjà terminé');
      }

      final departureAt = (data['departureAt'] as Timestamp?)?.toDate();

      if (departureAt == null) {
        throw StateError(
          'Ce trajet ancien doit être mis à jour '
          'avant sa clôture',
        );
      }

      if (DateTime.now().isBefore(departureAt)) {
        throw StateError('Impossible de terminer un trajet avant son départ');
      }

      transaction.update(tripRef, {
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> deleteTrip(PublishedTrip trip) async {
    final user = _auth.currentUser;

    if (user == null || trip.id == null || trip.driverId != user.uid) {
      throw StateError('Suppression non autorisée');
    }

    final tripRef = _db.collection('trips').doc(trip.id!);

    await _db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(tripRef);

      if (!snapshot.exists) {
        throw StateError('Ce trajet n’existe plus');
      }

      final data = snapshot.data()!;

      if (data['driverId'] != user.uid) {
        throw StateError('Suppression non autorisée');
      }

      if (data['status'] == 'completed') {
        throw StateError('Impossible de supprimer un trajet terminé');
      }

      final reservedPlaces = (data['reservedPlaces'] as num?)?.toInt() ?? 0;

      if (reservedPlaces > 0) {
        throw StateError('Ce trajet contient des réservations');
      }

      transaction.delete(tripRef);
    });
  }
}
