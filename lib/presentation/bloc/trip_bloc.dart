import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/trip_repository.dart';
import '../../domain/usecases/get_trips.dart';

import 'trip_event.dart';
import 'trip_state.dart';

class TripBloc extends Bloc<TripEvent, TripState> {
  final TripRepository repository;
  final GetTrips getTrips;

  TripBloc({required this.repository, required this.getTrips})
    : super(const TripInitial()) {
    on<TripEvent>(
      _onEvent,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
  }

  Future<void> _onEvent(TripEvent event, Emitter<TripState> emit) async {
    emit(const TripLoading());

    try {
      if (event is LoadTrips) {
        final trips = await getTrips();

        emit(TripLoaded(trips));
        return;
      }

      if (event is AddTrip) {
        await repository.addTrip(event.trip);

        await _emitSuccess(emit, 'Trajet publié avec succès');

        return;
      }

      if (event is UpdateTrip) {
        await repository.updateTrip(
          event.trip,
          departure: event.departure,
          destination: event.destination,
          date: event.date,
          time: event.time,
          places: event.places,
          price: event.price,
        );

        await _emitSuccess(emit, 'Trajet modifié avec succès');

        return;
      }

      if (event is CompleteTrip) {
        await repository.completeTrip(event.trip);

        await _emitSuccess(emit, 'Trajet terminé avec succès');

        return;
      }

      if (event is DeleteTrip) {
        await repository.deleteTrip(event.trip);

        await _emitSuccess(emit, 'Trajet supprimé avec succès');
      }
    } on StateError catch (e) {
      emit(TripError(e.message));
    } catch (e) {
      emit(const TripError('Une erreur est survenue. Veuillez réessayer.'));
    }
  }

  Future<void> _emitSuccess(Emitter<TripState> emit, String message) async {
    try {
      final trips = await getTrips();

      emit(TripOperationSuccess(message: message, trips: trips));
    } catch (e) {
      emit(
        TripError(
          '$message, mais actualisation impossible. '
          'Veuillez recharger les trajets.',
        ),
      );
    }
  }
}
