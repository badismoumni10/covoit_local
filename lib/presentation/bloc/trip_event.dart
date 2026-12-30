import '../../domain/entities/published_trip.dart';

abstract class TripEvent {
  const TripEvent();
}

class LoadTrips extends TripEvent {
  const LoadTrips();
}

class AddTrip extends TripEvent {
  final PublishedTrip trip;

  const AddTrip(this.trip);
}

class UpdateTrip extends TripEvent {
  final PublishedTrip trip;
  final String departure;
  final String destination;
  final String date;
  final String time;
  final int places;
  final double price;

  const UpdateTrip({
    required this.trip,
    required this.departure,
    required this.destination,
    required this.date,
    required this.time,
    required this.places,
    required this.price,
  });
}

class CompleteTrip extends TripEvent {
  final PublishedTrip trip;

  const CompleteTrip(this.trip);
}

class DeleteTrip extends TripEvent {
  final PublishedTrip trip;

  const DeleteTrip(this.trip);
}
