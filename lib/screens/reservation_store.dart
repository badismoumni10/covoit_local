import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'trip_store.dart';

class Reservation {
  final String? id;
  final String? passengerId;
  final String? driverId;
  final String? tripId;
  final String route;
  final String date;
  final String driver;
  final int places;
  final double total;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final PublishedTrip? trip;

  const Reservation({
    this.id,
    this.passengerId,
    this.driverId,
    this.tripId,
    required this.route,
    required this.date,
    required this.driver,
    required this.places,
    required this.total,
    this.status = 'Confirmée',
    this.paymentMethod = 'cash',
    this.paymentStatus = 'pending_cash',
    this.trip,
  });

  bool get isCompleted {
    if (trip?.isCompleted == true) {
      return true;
    }

    return TripStore.publications.any(
      (item) => item.id == tripId && item.isCompleted,
    );
  }
}

class ReservationStore {
  static final List<Reservation> reservations = [];

  // Enregistrer une réservation

  static Future<bool> addToFirebase(Reservation reservation) async {
    final user = FirebaseAuth.instance.currentUser;
    final tripId = reservation.trip?.id;

    if (user == null || tripId == null) {
      return false;
    }

    if (reservation.places <= 0) {
      return false;
    }

    final validPayment =
        (reservation.paymentMethod == 'cash' &&
            reservation.paymentStatus == 'pending_cash') ||
        (reservation.paymentMethod == 'simulated_card' &&
            reservation.paymentStatus == 'simulated_success');

    if (!validPayment) {
      return false;
    }

    final db = FirebaseFirestore.instance;

    final tripRef = db.collection('trips').doc(tripId);

    final reservationRef = db
        .collection('reservations')
        .doc('${tripId}_${user.uid}');

    return db.runTransaction<bool>((transaction) async {
      final tripDoc = await transaction.get(tripRef);

      final reservationDoc = await transaction.get(reservationRef);

      if (!tripDoc.exists || reservationDoc.exists) {
        return false;
      }

      final data = tripDoc.data()!;

      // Interdire les réservations sur un trajet terminé

      if (data['status'] == 'completed') {
        return false;
      }

      final departureAt = (data['departureAt'] as Timestamp?)?.toDate();

      if (departureAt != null && !departureAt.isAfter(DateTime.now())) {
        return false;
      }

      // Interdire au conducteur de réserver son trajet

      if (data['driverId'] == user.uid) {
        return false;
      }

      final places = (data['places'] as num).toInt();

      final reservedPlaces = (data['reservedPlaces'] as num?)?.toInt() ?? 0;

      if (reservation.places > places - reservedPlaces) {
        return false;
      }

      final price = (data['price'] as num).toDouble();

      transaction.set(reservationRef, {
        'tripId': tripId,
        'passengerId': user.uid,
        'passengerName': user.displayName ?? 'Passager',
        'driverId': data['driverId'],
        'driver': data['driverName'],
        'route': "${data['departure']} → ${data['destination']}",
        'date': "${data['date']} · ${data['time']}",
        'places': reservation.places,
        'total': price * reservation.places,
        'status': 'Confirmée',
        'paymentMethod': reservation.paymentMethod,
        'paymentStatus': reservation.paymentStatus,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(tripRef, {
        'reservedPlaces': reservedPlaces + reservation.places,
      });

      return true;
    });
  }

  // Charger les réservations du passager

  static Future<void> loadReservations() async {
    reservations.clear();

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('reservations')
        .where('passengerId', isEqualTo: user.uid)
        .get();

    final loadedReservations = snapshot.docs.map((doc) {
      final data = doc.data();

      return Reservation(
        id: doc.id,
        passengerId: data['passengerId'] as String,
        driverId: data['driverId'] as String?,
        tripId: data['tripId'] as String,
        route: data['route'] as String,
        date: data['date'] as String,
        driver: data['driver'] as String,
        places: (data['places'] as num).toInt(),
        total: (data['total'] as num).toDouble(),
        status: data['status'] as String,
        paymentMethod: data['paymentMethod'] as String? ?? 'cash',
        paymentStatus: data['paymentStatus'] as String? ?? 'pending_cash',
      );
    }).toList();

    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      return;
    }

    reservations
      ..clear()
      ..addAll(loadedReservations);
  }

  // Charger les passagers d'un trajet du conducteur

  static Future<List<Reservation>> loadTripPassengers(String tripId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return [];
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('reservations')
        .where('driverId', isEqualTo: user.uid)
        .get();

    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      return [];
    }

    return snapshot.docs.where((doc) => doc.data()['tripId'] == tripId).map((
      doc,
    ) {
      final data = doc.data();

      return Reservation(
        id: doc.id,
        passengerId: data['passengerId'] as String,
        driverId: data['driverId'] as String?,
        tripId: data['tripId'] as String,
        route: data['route'] as String,
        date: data['date'] as String,
        driver: data['driver'] as String,
        places: (data['places'] as num).toInt(),
        total: (data['total'] as num).toDouble(),
        status: data['status'] as String,
        paymentMethod: data['paymentMethod'] as String? ?? 'cash',
        paymentStatus: data['paymentStatus'] as String? ?? 'pending_cash',
      );
    }).toList();
  }

  // Ajouter une réservation locale

  static bool add(Reservation reservation) {
    if (reservation.isCompleted) {
      return false;
    }

    final trip = reservation.trip;

    if (trip != null) {
      if (!TripStore.publications.contains(trip)) {
        return false;
      }

      if (!trip.reserve(reservation.places)) {
        return false;
      }
    }

    reservations.insert(0, reservation);

    return true;
  }

  // Annuler une réservation dans Firebase

  static Future<bool> removeFromFirebase(Reservation reservation) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || reservation.id == null) {
      return false;
    }

    final db = FirebaseFirestore.instance;

    final reservationRef = db.collection('reservations').doc(reservation.id!);

    return db.runTransaction<bool>((transaction) async {
      final reservationDoc = await transaction.get(reservationRef);

      if (!reservationDoc.exists) {
        return false;
      }

      final data = reservationDoc.data()!;

      if (data['passengerId'] != user.uid) {
        return false;
      }

      final tripRef = db.collection('trips').doc(data['tripId'] as String);

      final tripDoc = await transaction.get(tripRef);

      if (!tripDoc.exists) {
        return false;
      }

      final tripData = tripDoc.data()!;

      // Interdire l'annulation après la fin du trajet

      if (tripData['status'] == 'completed') {
        return false;
      }

      final reservedPlaces = (tripData['reservedPlaces'] as num?)?.toInt() ?? 0;

      final quantity = (data['places'] as num).toInt();

      if (quantity <= 0 || quantity > reservedPlaces) {
        return false;
      }

      transaction.update(tripRef, {
        'reservedPlaces': reservedPlaces - quantity,
      });

      transaction.delete(reservationRef);

      return true;
    });
  }

  // Supprimer une réservation locale

  static void remove(Reservation reservation) {
    if (reservation.isCompleted) {
      return;
    }

    if (reservations.remove(reservation)) {
      reservation.trip?.cancelReservation(reservation.places);
    }
  }
}
