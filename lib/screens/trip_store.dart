import 'package:firebase_auth/firebase_auth.dart';

import '../data/repositories/firebase_trip_repository.dart';
import '../domain/entities/published_trip.dart';
import '../domain/usecases/get_trips.dart';

export '../domain/entities/published_trip.dart';

class TripStore {
  static final List<PublishedTrip> publications = [];

  static final FirebaseTripRepository _repository = FirebaseTripRepository();

  static final GetTrips _getTrips = GetTrips(_repository);

  static DateTime parseTripDate(String date, String time) {
    return _repository.parseTripDate(date, time);
  }

  static Future<void> loadTrips() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      publications.clear();
      return;
    }

    final trips = await _getTrips();

    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      return;
    }

    publications
      ..clear()
      ..addAll(trips);
  }

  static Future<void> add(PublishedTrip trip) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    await _repository.addTrip(trip);

    if (FirebaseAuth.instance.currentUser?.uid == uid) {
      await loadTrips();
    }
  }

  static Future<void> update(
    PublishedTrip trip, {
    required String departure,
    required String destination,
    required String date,
    required String time,
    required int places,
    required double price,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    await _repository.updateTrip(
      trip,
      departure: departure,
      destination: destination,
      date: date,
      time: time,
      places: places,
      price: price,
    );

    if (FirebaseAuth.instance.currentUser?.uid == uid) {
      await loadTrips();
    }
  }

  static Future<void> completeTrip(PublishedTrip trip) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    await _repository.completeTrip(trip);

    if (FirebaseAuth.instance.currentUser?.uid == uid) {
      await loadTrips();
    }
  }

  static Future<void> remove(PublishedTrip trip) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    await _repository.deleteTrip(trip);

    if (FirebaseAuth.instance.currentUser?.uid == uid) {
      publications.removeWhere((item) => item.id == trip.id);
    }
  }
}
