import '../entities/published_trip.dart';
import '../repositories/trip_repository.dart';

class GetTrips {
  final TripRepository repository;

  const GetTrips(this.repository);

  Future<List<PublishedTrip>> call() {
    return repository.getTrips();
  }
}
