import 'package:flutter_test/flutter_test.dart';
import 'package:covoit_local/domain/entities/published_trip.dart';

void main() {
  late PublishedTrip trip;

  setUp(() {
    trip = PublishedTrip(
      departure: 'Nabeul',
      destination: 'Tunis',
      date: '15/01/2027',
      time: '09:00',
      places: 4,
      price: 10.0,
    );
  });

  group('Tests unitaires - PublishedTrip', () {
    test('Nombre initial de places disponibles', () {
      expect(trip.availablePlaces, 4);
    });

    test('Reservation de deux places', () {
      expect(trip.reserve(2), isTrue);
      expect(trip.reservedPlaces, 2);
      expect(trip.availablePlaces, 2);
    });

    test('Refus de reservation au-dela des places disponibles', () {
      expect(trip.reserve(5), isFalse);
      expect(trip.availablePlaces, 4);
    });

    test('Refus des quantites invalides', () {
      expect(trip.reserve(0), isFalse);
      expect(trip.reserve(-1), isFalse);
      expect(trip.reservedPlaces, 0);
    });

    test('Reservation impossible lorsque le trajet est complet', () {
      trip.reserve(4);
      expect(trip.availablePlaces, 0);
      expect(trip.reserve(1), isFalse);
    });

    test('Annulation des places reservees', () {
      trip.reserve(2);
      trip.cancelReservation(2);
      expect(trip.availablePlaces, 4);
      expect(trip.reservedPlaces, 0);
    });

    test('Refus d une annulation invalide', () {
      trip.reserve(2);
      trip.cancelReservation(3);
      expect(trip.reservedPlaces, 2);
    });

    test('Reservation impossible sur un trajet termine', () {
      final completedTrip = PublishedTrip(
        departure: 'Nabeul',
        destination: 'Tunis',
        date: '15/01/2027',
        time: '09:00',
        places: 4,
        price: 10.0,
        status: 'completed',
      );

      expect(completedTrip.isCompleted, isTrue);
      expect(completedTrip.availablePlaces, 0);
      expect(completedTrip.reserve(1), isFalse);
    });

    test('Impossible de terminer un trajet avant son depart', () {
      final futureTrip = PublishedTrip(
        departure: 'Nabeul',
        destination: 'Tunis',
        date: '15/01/2027',
        time: '09:00',
        places: 4,
        price: 10.0,
        departureAt: DateTime.now().add(const Duration(days: 1)),
      );

      expect(futureTrip.canComplete, isFalse);
    });

    test('Possibilite de terminer un trajet apres son depart', () {
      final pastTrip = PublishedTrip(
        departure: 'Nabeul',
        destination: 'Tunis',
        date: '15/01/2027',
        time: '09:00',
        places: 4,
        price: 10.0,
        departureAt: DateTime.now().subtract(const Duration(days: 1)),
      );

      expect(pastTrip.canComplete, isTrue);
    });
  });
}
