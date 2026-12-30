import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/repositories/firebase_trip_repository.dart';
import '../domain/usecases/get_trips.dart';
import '../presentation/bloc/trip_bloc.dart';
import '../presentation/bloc/trip_event.dart';
import '../presentation/bloc/trip_state.dart';

import 'publish_trip_screen.dart';
import 'messages_screen.dart';
import 'reservation_store.dart';
import 'trip_store.dart';
import 'conversations_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';
import 'review_dialog.dart';

class MyTripsScreen extends StatefulWidget {
  final bool initialShowReservations;

  const MyTripsScreen({super.key, this.initialShowReservations = true});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const red = Color(0xFFDC2626);
  static const gold = Color(0xFFF59E0B);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  late final TripBloc tripBloc;
  late bool showReservations;

  bool isLoading = true;
  bool hasLoadingError = false;
  bool isSaving = false;
  bool isRefreshing = false;
  bool blocBusy = false;

  @override
  void initState() {
    super.initState();

    showReservations = widget.initialShowReservations;

    final repository = FirebaseTripRepository();

    tripBloc = TripBloc(repository: repository, getTrips: GetTrips(repository));

    refreshData();
  }

  @override
  void dispose() {
    tripBloc.close();
    super.dispose();
  }

  Future<TripState> dispatchEvent(TripEvent event) async {
    if (blocBusy || tripBloc.isClosed) {
      throw StateError('Une opération est déjà en cours.');
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      throw StateError('Utilisateur non connecté');
    }

    blocBusy = true;

    try {
      final result = tripBloc.stream.firstWhere(
        (state) =>
            state is TripLoaded ||
            state is TripOperationSuccess ||
            state is TripError,
      );

      tripBloc.add(event);

      final state = await result;

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Session terminée.');
      }

      if (state is TripLoaded) {
        synchronizeTrips(state.trips);
      }

      if (state is TripOperationSuccess) {
        synchronizeTrips(state.trips);
      }

      return state;
    } finally {
      blocBusy = false;
    }
  }

  void synchronizeTrips(List<PublishedTrip> trips) {
    final updatedTrips = List<PublishedTrip>.of(trips);

    TripStore.publications
      ..clear()
      ..addAll(updatedTrips);
  }

  Future<void> refreshData({bool duringSave = false}) async {
    if (!mounted || isRefreshing || (isSaving && !duringSave)) {
      return;
    }

    isRefreshing = true;

    setState(() {
      isLoading = true;
      hasLoadingError = false;
    });

    try {
      await ReservationStore.loadReservations();

      if (!mounted) return;

      final state = await dispatchEvent(const LoadTrips());

      if (state is TripError) {
        throw StateError(state.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => hasLoadingError = true);
      }
    } finally {
      isRefreshing = false;

      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> executeTripOperation(TripEvent event) async {
    final state = await dispatchEvent(event);

    if (!mounted) return;

    if (state is TripOperationSuccess) {
      setState(() {});
      notify(state.message);
    } else if (state is TripError) {
      notify(state.message);
      await refreshData(duringSave: true);
    }
  }

  List<PublishedTrip> get myPublications {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return [];

    return TripStore.publications
        .where((trip) => trip.driverId == uid)
        .toList();
  }

  void notify(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void comingSoon() {
    notify('Fonctionnalité bientôt disponible');
  }

  Future<void> openScreen(Widget screen) async {
    if (isSaving || !mounted) return;

    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

    if (mounted && FirebaseAuth.instance.currentUser != null) {
      await refreshData();
    }
  }

  Future<void> confirmAction({
    required String title,
    required String message,
    required String action,
    required FutureOr<void> Function() onConfirm,
    Color actionColor = red,
  }) async {
    if (isSaving || isLoading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Retour'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action, style: TextStyle(color: actionColor)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || isSaving || isLoading) {
      return;
    }

    setState(() => isSaving = true);

    try {
      await onConfirm();
    } catch (e) {
      notify(
        e is StateError
            ? e.message.toString()
            : 'Impossible de terminer cette action.',
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  // Terminer un trajet avec BLoC

  Future<void> finishTrip(PublishedTrip trip) async {
    if (trip.isCompleted) {
      notify('Ce trajet est déjà terminé.');
      return;
    }

    if (trip.departureAt == null) {
      notify('Date de départ incompatible.');
      return;
    }

    if (!trip.canComplete) {
      notify('Vous devez attendre la date de départ.');
      return;
    }

    await confirmAction(
      title: 'Terminer le trajet ?',
      message:
          'Confirmez-vous que ce trajet a été effectué ? '
          'Cette action est définitive et permettra '
          'aux participants de donner leur avis.',
      action: 'Terminer',
      actionColor: green,
      onConfirm: () async {
        await executeTripOperation(CompleteTrip(trip));
      },
    );
  }

  // Supprimer un trajet avec BLoC

  Future<void> deleteTrip(PublishedTrip trip) async {
    if (trip.reservedPlaces > 0) {
      notify(
        'Impossible de supprimer un trajet '
        'avec des réservations actives.',
      );
      return;
    }

    await confirmAction(
      title: 'Supprimer le trajet ?',
      message: 'Voulez-vous vraiment supprimer cette publication ?',
      action: 'Supprimer',
      onConfirm: () async {
        await executeTripOperation(DeleteTrip(trip));
      },
    );
  }

  // Annuler une réservation

  Future<void> cancelReservation(Reservation reservation) async {
    await confirmAction(
      title: 'Annuler la réservation ?',
      message: 'Voulez-vous vraiment annuler cette réservation ?',
      action: 'Annuler',
      onConfirm: () async {
        final success = await ReservationStore.removeFromFirebase(reservation);

        if (!success) {
          throw StateError('Annulation impossible');
        }

        await refreshData(duringSave: true);

        notify('Réservation annulée.');
      },
    );
  }

  // Donner un avis

  Future<void> openReview({
    required String reservationId,
    required String reviewedName,
  }) async {
    if (isSaving || !mounted) return;

    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReviewDialog(
        reservationId: reservationId,
        reviewedName: reviewedName,
      ),
    );

    if (success == true && mounted) {
      notify('Votre avis a été publié avec succès.');
    }
  }

  // Noter les passagers

  Future<void> reviewPassengers(PublishedTrip trip) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null ||
        trip.id == null ||
        trip.driverId != uid ||
        !trip.isCompleted ||
        isSaving) {
      return;
    }

    setState(() => isSaving = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('reservations')
          .where('driverId', isEqualTo: uid)
          .get();

      final passengers = snapshot.docs.where((doc) {
        final data = doc.data();

        return data['tripId'] == trip.id && data['status'] == 'Confirmée';
      }).toList();

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) {
        return;
      }

      setState(() => isSaving = false);

      if (passengers.isEmpty) {
        notify('Aucun passager à noter.');
        return;
      }

      final selected = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Noter les passagers'),
          content: SizedBox(
            width: 310,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Sélectionnez un passager.',
                    style: TextStyle(color: grey),
                  ),
                  const SizedBox(height: 12),
                  for (final passenger in passengers)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFEAF2FF),
                        child: Icon(Icons.person_outline, color: blue),
                      ),
                      title: Text(
                        passenger.data()['passengerName'] as String? ??
                            'Passager',
                      ),
                      subtitle: Text("${passenger.data()['places']} place(s)"),
                      trailing: const Icon(Icons.star_outline, color: gold),
                      onTap: () => Navigator.pop(dialogContext, passenger.id),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );

      if (selected == null || !mounted) return;

      final passenger = passengers.firstWhere((doc) => doc.id == selected);

      await openReview(
        reservationId: passenger.id,
        reviewedName:
            passenger.data()['passengerName'] as String? ?? 'Passager',
      );
    } catch (e) {
      notify('Impossible de charger les passagers.');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  // Modifier un trajet avec BLoC

  Future<void> editTrip(PublishedTrip trip) async {
    if (isSaving || isLoading) return;

    if (trip.isCompleted) {
      notify('Impossible de modifier un trajet terminé.');
      return;
    }

    if (trip.reservedPlaces > 0) {
      notify(
        'Impossible de modifier un trajet '
        'avec des réservations actives.',
      );
      return;
    }

    String departure = trip.departure;
    String destination = trip.destination;
    String placesText = trip.places.toString();
    String priceText = trip.price.toString();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    DateTime selectedDate = today;
    TimeOfDay selectedTime = TimeOfDay.now();

    try {
      final parsed = TripStore.parseTripDate(trip.date, trip.time);

      if (!parsed.isBefore(today)) {
        selectedDate = DateTime(parsed.year, parsed.month, parsed.day);
      }

      selectedTime = TimeOfDay(hour: parsed.hour, minute: parsed.minute);
    } catch (_) {}

    final formKey = GlobalKey<FormState>();

    String? dateError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final dateText =
                '${selectedDate.day}/'
                '${selectedDate.month}/'
                '${selectedDate.year}';

            final timeText =
                '${selectedTime.hour.toString().padLeft(2, '0')}:'
                '${selectedTime.minute.toString().padLeft(2, '0')}';

            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text('Modifier le trajet'),
              content: SizedBox(
                width: 310,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          initialValue: departure,
                          maxLength: 100,
                          decoration: const InputDecoration(
                            labelText: 'Ville de départ',
                            prefixIcon: Icon(Icons.my_location),
                            border: OutlineInputBorder(),
                            counterText: '',
                          ),
                          onChanged: (value) {
                            departure = value.trim();
                          },
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Saisissez une ville';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          initialValue: destination,
                          maxLength: 100,
                          decoration: const InputDecoration(
                            labelText: 'Destination',
                            prefixIcon: Icon(Icons.location_on_outlined),
                            border: OutlineInputBorder(),
                            counterText: '',
                          ),
                          onChanged: (value) {
                            destination = value.trim();
                          },
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Saisissez une destination';
                            }

                            if (value.trim().toLowerCase() ==
                                departure.toLowerCase()) {
                              return 'Choisissez une autre ville';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(dateText),
                            onPressed: () async {
                              final lastDate = DateTime(
                                today.year + 5,
                                today.month,
                                today.day,
                              );

                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedDate.isAfter(lastDate)
                                    ? lastDate
                                    : selectedDate,
                                firstDate: today,
                                lastDate: lastDate,
                              );

                              if (picked != null && context.mounted) {
                                setDialogState(() {
                                  selectedDate = picked;
                                  dateError = null;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.access_time),
                            label: Text(timeText),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: selectedTime,
                              );

                              if (picked != null && context.mounted) {
                                setDialogState(() {
                                  selectedTime = picked;
                                  dateError = null;
                                });
                              }
                            },
                          ),
                        ),
                        if (dateError != null)
                          Text(
                            dateError!,
                            style: const TextStyle(color: red, fontSize: 12),
                          ),
                        const SizedBox(height: 14),
                        TextFormField(
                          initialValue: placesText,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de places',
                            prefixIcon: Icon(Icons.event_seat_outlined),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            placesText = value;
                          },
                          validator: (value) {
                            final places = int.tryParse(value?.trim() ?? '');

                            if (places == null || places < 1 || places > 8) {
                              return 'Entre 1 et 8 places';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          initialValue: priceText,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Prix par place',
                            suffixText: 'DT',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            priceText = value;
                          },
                          validator: (value) {
                            final price = double.tryParse(
                              (value ?? '').trim().replaceAll(',', '.'),
                            );

                            if (price == null ||
                                !price.isFinite ||
                                price <= 0 ||
                                price >= 1000000) {
                              return 'Prix invalide';
                            }

                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) {
                      return;
                    }

                    final tripDateTime = DateTime(
                      selectedDate.year,
                      selectedDate.month,
                      selectedDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );

                    if (!tripDateTime.isAfter(DateTime.now())) {
                      setDialogState(() {
                        dateError = 'Choisissez une date et une heure futures.';
                      });
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted || isSaving || isLoading) {
      return;
    }

    setState(() => isSaving = true);

    try {
      await executeTripOperation(
        UpdateTrip(
          trip: trip,
          departure: departure,
          destination: destination,
          date:
              '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
          time:
              '${selectedTime.hour.toString().padLeft(2, '0')}:'
              '${selectedTime.minute.toString().padLeft(2, '0')}',
          places: int.parse(placesText.trim()),
          price: double.parse(priceText.trim().replaceAll(',', '.')),
        ),
      );
    } catch (e) {
      notify(
        e is StateError ? e.message.toString() : 'Modification impossible.',
      );

      await refreshData(duringSave: true);
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  // Carte blanche

  Widget card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  Widget tabButton(String label, bool isReservation) {
    final selected = showReservations == isReservation;

    return Expanded(
      child: SizedBox(
        height: 44,
        child: OutlinedButton(
          onPressed: () {
            setState(() {
              showReservations = isReservation;
            });
          },
          style: OutlinedButton.styleFrom(
            backgroundColor: selected ? blue : Colors.white,
            foregroundColor: selected ? Colors.white : grey,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            side: BorderSide(color: selected ? blue : border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget statusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget actionButton({
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: SizedBox(
        height: 40,
        child: OutlinedButton(
          onPressed: isSaving ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ),
    );
  }

  Widget fullActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton.icon(
        onPressed: isSaving ? null : onPressed,
        icon: Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  // Carte de réservation

  Widget reservationCard({required Reservation reservation}) {
    final completed = reservation.isCompleted;

    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reservation.route,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: dark,
                  ),
                ),
              ),
              statusBadge(
                completed ? 'Terminé' : reservation.status,
                completed ? blue : green,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 16, color: grey),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reservation.date,
                  style: const TextStyle(fontSize: 13, color: grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.person_outline, color: blue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reservation.driver,
                  style: const TextStyle(fontSize: 14, color: dark),
                ),
              ),
              Text(
                '${reservation.total} DT',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${reservation.places} '
            '${reservation.places == 1 ? "place réservée" : "places réservées"}',
            style: const TextStyle(fontSize: 12, color: grey),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                reservation.paymentMethod == 'simulated_card'
                    ? Icons.credit_card
                    : Icons.payments_outlined,
                size: 16,
                color: grey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  reservation.paymentMethod == 'simulated_card'
                      ? 'Paiement en ligne simulé'
                      : 'Paiement en espèces',
                  style: const TextStyle(fontSize: 12, color: grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (completed) ...[
            fullActionButton(
              label: 'Noter le conducteur',
              icon: Icons.star_rounded,
              color: gold,
              onPressed: reservation.id == null
                  ? null
                  : () => openReview(
                      reservationId: reservation.id!,
                      reviewedName: reservation.driver,
                    ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Partagez votre expérience du trajet.',
              style: TextStyle(color: grey, fontSize: 12),
            ),
          ] else ...[
            Row(
              children: [
                actionButton(
                  label: 'Contacter',
                  color: blue,
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (_) => MessagesScreen(
                        driverName: reservation.driver,
                        trip: reservation.route,
                        reservationId: reservation.id,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                actionButton(
                  label: 'Annuler',
                  color: red,
                  onPressed: () => cancelReservation(reservation),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Carte de publication

  Widget publicationCard(PublishedTrip trip) {
    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${trip.departure} → ${trip.destination}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: dark,
                  ),
                ),
              ),
              statusBadge(
                trip.isCompleted ? 'Terminé' : 'Publié',
                trip.isCompleted ? blue : green,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 16, color: grey),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${trip.date} · ${trip.time}',
                  style: const TextStyle(fontSize: 13, color: grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${trip.places} '
                      '${trip.places == 1 ? "place proposée" : "places proposées"}',
                      style: const TextStyle(fontSize: 14, color: dark),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${trip.reservedPlaces} '
                      '${trip.reservedPlaces <= 1 ? "place réservée" : "places réservées"}',
                      style: const TextStyle(fontSize: 13, color: grey),
                    ),
                  ],
                ),
              ),
              Text(
                '${trip.price == trip.price.roundToDouble() ? trip.price.toInt() : trip.price} DT',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (trip.isCompleted) ...[
            fullActionButton(
              label: 'Noter les passagers',
              icon: Icons.star_rounded,
              color: gold,
              onPressed: trip.reservedPlaces > 0
                  ? () => reviewPassengers(trip)
                  : null,
            ),
            const SizedBox(height: 8),
            const Text(
              'Ce trajet est clôturé.',
              style: TextStyle(fontSize: 12, color: grey),
            ),
          ] else ...[
            Row(
              children: [
                actionButton(
                  label: 'Modifier',
                  color: blue,
                  onPressed: () => editTrip(trip),
                ),
                const SizedBox(width: 12),
                actionButton(
                  label: 'Supprimer',
                  color: red,
                  onPressed: () => deleteTrip(trip),
                ),
              ],
            ),
            const SizedBox(height: 12),
            fullActionButton(
              label: 'Terminer le trajet',
              icon: Icons.check_circle_outline,
              color: green,
              onPressed: trip.canComplete ? () => finishTrip(trip) : null,
            ),
            const SizedBox(height: 8),
            if (trip.departureAt == null)
              const Text(
                'Ancien trajet : date de départ à mettre à jour.',
                style: TextStyle(fontSize: 12, color: grey),
              )
            else if (!trip.canComplete)
              const Text(
                'Disponible après l’heure de départ.',
                style: TextStyle(fontSize: 12, color: grey),
              ),
          ],
        ],
      ),
    );
  }

  Widget emptyState(String message) {
    return card(
      child: Column(
        children: [
          const Icon(Icons.directions_car_outlined, size: 48, color: grey),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: grey),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: RefreshIndicator(
              color: blue,
              onRefresh: refreshData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (isSaving) return;

                              Navigator.popUntil(
                                context,
                                (route) => route.isFirst,
                              );
                            },
                            child: const Text(
                              'CoVoiturage',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: blue,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: comingSoon,
                          icon: const Icon(
                            Icons.notifications_none,
                            color: dark,
                          ),
                        ),
                        IconButton(
                          onPressed: isSaving
                              ? null
                              : () => openScreen(const ProfileScreen()),
                          icon: const Icon(
                            Icons.account_circle_outlined,
                            color: dark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Mes trajets',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Gérez vos réservations et vos trajets.',
                      style: TextStyle(fontSize: 14, color: grey),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        tabButton('Mes réservations', true),
                        const SizedBox(width: 12),
                        tabButton('Mes publications', false),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (isSaving)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(),
                      ),
                    if (isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (hasLoadingError)
                      Center(
                        child: Column(
                          children: [
                            const Text('Erreur de chargement des trajets.'),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => refreshData(),
                              child: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      )
                    else if (showReservations) ...[
                      for (final reservation
                          in ReservationStore.reservations) ...[
                        reservationCard(reservation: reservation),
                        const SizedBox(height: 16),
                      ],
                      if (ReservationStore.reservations.isEmpty)
                        emptyState('Vous n’avez aucune réservation.'),
                    ] else ...[
                      for (final trip in myPublications) ...[
                        publicationCard(trip),
                        const SizedBox(height: 16),
                      ],
                      if (myPublications.isEmpty)
                        emptyState('Vous n’avez aucun trajet publié.'),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () => openScreen(const PublishTripScreen()),
                          icon: const Icon(Icons.add),
                          label: const Text(
                            'Publier un nouveau trajet',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: blue,
                            side: const BorderSide(color: blue),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: border)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          currentIndex: 1,
          selectedItemColor: blue,
          unselectedItemColor: grey,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          onTap: (index) {
            if (isSaving) return;

            if (index == 0) {
              Navigator.popUntil(context, (route) => route.isFirst);
            } else if (index == 2) {
              openScreen(const MapScreen());
            } else if (index == 3) {
              openScreen(const ConversationsScreen());
            } else if (index == 4) {
              openScreen(const ProfileScreen());
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.search),
              label: 'Rechercher',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.directions_car_outlined),
              label: 'Mes trajets',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.location_on_outlined),
              label: 'Carte',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              label: 'Messages',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
