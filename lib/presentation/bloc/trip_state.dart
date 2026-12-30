import '../../domain/entities/published_trip.dart';

abstract class TripState {
  const TripState();
}

class TripInitial extends TripState {
  const TripInitial();
}

class TripLoading extends TripState {
  const TripLoading();
}

class TripLoaded extends TripState {
  final List<PublishedTrip> trips;

  const TripLoaded(this.trips);
}

class TripOperationSuccess extends TripState {
  final String message;
  final List<PublishedTrip> trips;

  const TripOperationSuccess({required this.message, required this.trips});
}

class TripError extends TripState {
  final String message;

  const TripError(this.message);
}
