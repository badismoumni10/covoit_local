import '../entities/published_trip.dart';

abstract class TripRepository {
  Future<List<PublishedTrip>> getTrips();

  Future<void> addTrip(PublishedTrip trip);

  Future<void> updateTrip(
    PublishedTrip trip, {
    required String departure,
    required String destination,
    required String date,
    required String time,
    required int places,
    required double price,
  });

  Future<void> completeTrip(PublishedTrip trip);

  Future<void> deleteTrip(PublishedTrip trip);
}
