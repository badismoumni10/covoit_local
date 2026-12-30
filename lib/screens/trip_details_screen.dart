import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'reservation_screen.dart';
import 'my_trips_screen.dart';
import 'trip_store.dart';
import 'conversations_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';

class TripDetailsScreen extends StatefulWidget {
  final String driver;
  final String rating;
  final String departureTime;
  final String arrivalTime;
  final String departure;
  final String destination;
  final String date;
  final String duration;
  final String vehicle;
  final double price;
  final int availablePlaces;
  final PublishedTrip? publishedTrip;

  const TripDetailsScreen({
    super.key,
    this.driver = 'Conducteur',
    this.rating = 'Non noté',
    this.departureTime = 'Non précisée',
    this.arrivalTime = 'Non précisée',
    this.departure = 'Non renseigné',
    this.destination = 'Non renseignée',
    this.date = 'Non précisée',
    this.duration = 'Non estimée',
    this.vehicle = 'Véhicule non renseigné',
    this.price = 0,
    this.availablePlaces = 0,
    this.publishedTrip,
  });

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  PublishedTrip? currentTrip;
  bool isRefreshing = false;
  bool tripUnavailable = false;

  @override
  void initState() {
    super.initState();
    currentTrip = widget.publishedTrip;
  }

  String get driver => currentTrip?.driverName ?? widget.driver;

  String get rating => widget.rating;

  String get departureTime => currentTrip?.time ?? widget.departureTime;

  String get arrivalTime => widget.arrivalTime;

  String get departure => currentTrip?.departure ?? widget.departure;

  String get destination => currentTrip?.destination ?? widget.destination;

  String get date => currentTrip?.date ?? widget.date;

  String get duration => 'Durée non estimée';

  String get vehicle => widget.vehicle;

  double get price => currentTrip?.price ?? widget.price;

  int get availablePlaces => tripUnavailable
      ? 0
      : currentTrip?.availablePlaces ?? widget.availablePlaces;

  bool get isOwnTrip {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return uid != null && currentTrip?.driverId == uid;
  }

  void comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité bientôt disponible')),
    );
  }

  Future<void> refreshTrip() async {
    final tripId = currentTrip?.id;

    if (tripId == null || isRefreshing) return;

    setState(() {
      isRefreshing = true;
    });

    try {
      await TripStore.loadTrips();

      PublishedTrip? updatedTrip;

      for (final trip in TripStore.publications) {
        if (trip.id == tripId) {
          updatedTrip = trip;
          break;
        }
      }

      if (!mounted) return;

      setState(() {
        tripUnavailable = updatedTrip == null;

        if (updatedTrip != null) {
          currentTrip = updatedTrip;
        }
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’actualiser le trajet.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isRefreshing = false;
        });
      }
    }
  }

  void openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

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

  Widget locationRow(String time, String city, Color color) {
    return Row(
      children: [
        Icon(Icons.location_on_outlined, color: color, size: 24),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            time,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: dark,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            city,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: dark,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> openReservation() async {
    if (isOwnTrip ||
        availablePlaces <= 0 ||
        tripUnavailable ||
        currentTrip?.id == null ||
        isRefreshing) {
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReservationScreen(
          driver: driver,
          departure: departure,
          destination: destination,
          departureTime: departureTime,
          arrivalTime: arrivalTime,
          date: date,
          availablePlaces: availablePlaces,
          pricePerPlace: price,
          publishedTrip: currentTrip,
        ),
      ),
    );

    if (mounted) {
      await refreshTrip();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canReserve =
        !isOwnTrip &&
        availablePlaces > 0 &&
        !tripUnavailable &&
        !isRefreshing &&
        currentTrip?.id != null;

    return Scaffold(
      backgroundColor: background,

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: RefreshIndicator(
              onRefresh: refreshTrip,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.maybePop(context);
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
                          onPressed: openProfile,
                          icon: const Icon(
                            Icons.account_circle_outlined,
                            color: dark,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Détails du trajet',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),

                    const SizedBox(height: 18),

                    if (isRefreshing) const LinearProgressIndicator(),

                    if (tripUnavailable)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Ce trajet n’est plus disponible.',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                    // Informations du trajet
                    card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                color: grey,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  date,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: grey,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          locationRow(departureTime, departure, blue),

                          Row(
                            children: [
                              Container(
                                width: 2,
                                height: 32,
                                margin: const EdgeInsets.only(
                                  left: 11,
                                  right: 23,
                                ),
                                color: border,
                              ),
                              const Icon(Icons.schedule, size: 16, color: grey),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  duration,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: grey,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          locationRow(arrivalTime, destination, green),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Votre conducteur',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Informations du conducteur
                    card(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                radius: 28,
                                backgroundColor: Color(0xFFDBEAFE),
                                child: Icon(
                                  Icons.person_outline,
                                  size: 32,
                                  color: blue,
                                ),
                              ),

                              const SizedBox(width: 14),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      driver,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: dark,
                                      ),
                                    ),

                                    const SizedBox(height: 6),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star,
                                          size: 18,
                                          color: Color(0xFFF59E0B),
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            rating,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: grey,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          const Divider(color: border),

                          Row(
                            children: [
                              const Icon(
                                Icons.directions_car_outlined,
                                size: 22,
                                color: blue,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  vehicle,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: dark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Préférences du trajet
                    if (currentTrip != null) ...[
                      const Text(
                        'Préférences du trajet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),

                      const SizedBox(height: 12),

                      card(
                        child: Column(
                          children: [
                            preferenceRow(
                              Icons.smoke_free,
                              'Non-fumeur',
                              currentTrip!.nonSmoker,
                            ),
                            const Divider(color: border),
                            preferenceRow(
                              Icons.pets_outlined,
                              'Animaux acceptés',
                              currentTrip!.animals,
                            ),
                            const Divider(color: border),
                            preferenceRow(
                              Icons.luggage_outlined,
                              'Bagages acceptés',
                              currentTrip!.luggage,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),
                    ],

                    // Prix et places disponibles
                    card(
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Prix par personne',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: dark,
                                  ),
                                ),
                              ),
                              Text(
                                '${price.toStringAsFixed(2)} DT',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: blue,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Icon(
                                Icons.event_seat_outlined,
                                color: availablePlaces > 0 ? green : Colors.red,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '$availablePlaces ${availablePlaces == 1 ? "place disponible" : "places disponibles"}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: availablePlaces > 0
                                        ? green
                                        : Colors.red,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    if (isOwnTrip) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Vous êtes le conducteur de ce trajet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Bouton Réserver
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: canReserve ? openReservation : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: blue,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFE2E8F0),
                          disabledForegroundColor: grey,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          isOwnTrip
                              ? 'Votre propre trajet'
                              : tripUnavailable
                              ? 'Trajet indisponible'
                              : availablePlaces <= 0
                              ? 'Trajet complet'
                              : 'Réserver une place',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),

      // Barre de navigation
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: border)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          currentIndex: 0,
          selectedItemColor: blue,
          unselectedItemColor: grey,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          onTap: (index) {
            if (index == 0) {
              Navigator.popUntil(context, (route) => route.isFirst);
            } else if (index == 1) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MyTripsScreen()),
              );
            } else if (index == 2) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MapScreen()),
              );
            } else if (index == 3) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ConversationsScreen(),
                ),
              );
            } else if (index == 4) {
              openProfile();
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

  Widget preferenceRow(IconData icon, String label, bool enabled) {
    return Row(
      children: [
        Icon(icon, size: 22, color: blue),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 14, color: dark)),
        ),
        Icon(
          enabled ? Icons.check_circle_outline : Icons.remove_circle_outline,
          color: enabled ? green : grey,
          size: 22,
        ),
      ],
    );
  }
}
