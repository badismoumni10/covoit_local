class PublishedTrip {
  final String? id;
  final String? driverId;
  final String? driverName;

  final String departure;
  final String destination;
  final String date;
  final String time;

  final int places;
  final double price;

  final bool nonSmoker;
  final bool animals;
  final bool luggage;

  final String status;
  final DateTime? departureAt;
  final DateTime? completedAt;

  int reservedPlaces = 0;

  PublishedTrip({
    this.id,
    this.driverId,
    this.driverName,
    required this.departure,
    required this.destination,
    required this.date,
    required this.time,
    required this.places,
    required this.price,
    this.nonSmoker = false,
    this.animals = false,
    this.luggage = false,
    this.status = 'published',
    this.departureAt,
    this.completedAt,
  });

  bool get isCompleted => status == 'completed';

  bool get canComplete =>
      !isCompleted &&
      departureAt != null &&
      !DateTime.now().isBefore(departureAt!);

  int get availablePlaces => isCompleted ? 0 : places - reservedPlaces;

  bool reserve(int quantity) {
    if (isCompleted || quantity <= 0 || quantity > availablePlaces) {
      return false;
    }

    reservedPlaces += quantity;
    return true;
  }

  void cancelReservation(int quantity) {
    if (!isCompleted && quantity > 0 && quantity <= reservedPlaces) {
      reservedPlaces -= quantity;
    }
  }
}
