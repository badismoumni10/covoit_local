import 'package:flutter/material.dart';
import 'trip_details_screen.dart';
import 'my_trips_screen.dart';
import 'filters_dialog.dart';
import 'trip_store.dart';
import 'conversations_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';

class SearchScreen extends StatefulWidget {
  final String departure;
  final String destination;
  final String date;

  const SearchScreen({
    super.key,
    this.departure = 'Tunis',
    this.destination = 'Nabeul',
    this.date = '16/12/2026',
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  TripFilters filters = const TripFilters();
  bool isLoading = true;
  bool hasLoadingError = false;

  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    refreshTrips();
  }

  Future<void> refreshTrips() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      hasLoadingError = false;
    });

    try {
      await TripStore.loadTrips();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        hasLoadingError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> openFilters() async {
    final result = await showDialog<TripFilters>(
      context: context,
      builder: (context) => FiltersDialog(initialFilters: filters),
    );

    if (result != null && mounted) {
      setState(() {
        filters = result;
      });
    }
  }

  Future<void> openScreen(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );

    if (mounted) {
      await refreshTrips();
    }
  }

  Future<void> openProfile() async {
    await openScreen(const ProfileScreen());
  }

  Future<void> navigateTo(int index) async {
    switch (index) {
      case 0:
        Navigator.popUntil(context, (route) => route.isFirst);
        break;

      case 1:
        await openScreen(const MyTripsScreen());
        break;

      case 2:
        await openScreen(const MapScreen());
        break;

      case 3:
        await openScreen(const ConversationsScreen());
        break;

      case 4:
        await openProfile();
        break;
    }
  }

  List<Map<String, dynamic>> get filteredTrips {
    final publishedTrips = TripStore.publications
        .where(
          (trip) =>
              trip.departure.trim().toLowerCase() ==
                  widget.departure.trim().toLowerCase() &&
              trip.destination.trim().toLowerCase() ==
                  widget.destination.trim().toLowerCase() &&
              trip.date == widget.date &&
              trip.availablePlaces > 0,
        )
        .map<Map<String, dynamic>>(
          (trip) => {
            'time': '${trip.time} → Non précisée',
            'price': trip.price,
            'trip': trip,
            'driver': trip.driverName ?? 'Conducteur',
            'rating': 'Non noté',
            'places':
                '${trip.availablePlaces} ${trip.availablePlaces == 1 ? "place libre" : "places libres"}',
            'nonSmoker': trip.nonSmoker,
            'animals': trip.animals,
            'luggage': trip.luggage,
          },
        )
        .toList();

    return publishedTrips.where((trip) {
      return trip['price'] <= filters.maxPrice &&
          (!filters.nonSmoker || trip['nonSmoker'] == true) &&
          (!filters.animals || trip['animals'] == true) &&
          (!filters.luggage || trip['luggage'] == true);
    }).toList();
  }

  void comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité bientôt disponible')),
    );
  }

  Widget tripCard({
    required String time,
    required String price,
    required String driver,
    required String rating,
    required String places,
    PublishedTrip? publishedTrip,
  }) {
    return InkWell(
      onTap: () async {
        await openScreen(
          TripDetailsScreen(
            departure: widget.departure,
            destination: widget.destination,
            date: widget.date,
            driver: driver,
            rating: rating,
            departureTime: time.split(' → ')[0],
            arrivalTime: time.split(' → ')[1],
            price: double.parse(price.split(' ')[0]),
            availablePlaces: int.parse(places.split(' ')[0]),
            publishedTrip: publishedTrip,
            vehicle: 'Véhicule non renseigné',
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    time,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: blue,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFDBEAFE),
                  child: Icon(Icons.person_outline, color: blue, size: 22),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    driver,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: dark,
                    ),
                  ),
                ),

                const Icon(Icons.star, color: Color(0xFFF59E0B), size: 17),

                const SizedBox(width: 4),

                Text(rating, style: const TextStyle(fontSize: 13, color: grey)),
              ],
            ),

            const SizedBox(height: 8),

            Row(
              children: [
                const Icon(Icons.event_seat_outlined, color: green, size: 17),

                const SizedBox(width: 6),

                Text(
                  places,
                  style: const TextStyle(
                    fontSize: 13,
                    color: green,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const Spacer(),

                const Icon(Icons.chevron_right, color: grey, size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: SingleChildScrollView(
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
                            Navigator.popUntil(
                              context,
                              (route) => route.isFirst,
                            );
                          },
                          child: const Text(
                            'CoVoiturage',
                            style: TextStyle(
                              color: blue,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      IconButton(
                        onPressed: comingSoon,
                        icon: const Icon(Icons.notifications_none, color: dark),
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
                    'Résultats de recherche',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Trouvez le trajet qui vous convient.',
                    style: TextStyle(fontSize: 14, color: grey),
                  ),

                  const SizedBox(height: 20),

                  // Récapitulatif de recherche
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.departure} → ${widget.destination}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: dark,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text(
                                '${widget.date} · 1 passager',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: grey,
                                ),
                              ),
                            ],
                          ),
                        ),

                        OutlinedButton(
                          onPressed: () {
                            Navigator.maybePop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: blue,
                            side: const BorderSide(color: blue),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Modifier'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Nombre de résultats et filtres
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isLoading
                              ? 'Chargement des trajets...'
                              : hasLoadingError
                              ? 'Recherche indisponible'
                              : '${filteredTrips.length} trajet(s) disponible(s)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),
                      ),

                      OutlinedButton.icon(
                        onPressed: openFilters,
                        icon: const Icon(Icons.tune, size: 18),
                        label: const Text('Filtres'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: blue,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (hasLoadingError)
                    Center(
                      child: Column(
                        children: [
                          const Text('Erreur de chargement des trajets.'),

                          const SizedBox(height: 12),

                          OutlinedButton(
                            onPressed: refreshTrips,
                            child: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    )
                  else if (filteredTrips.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: border),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.search_off, size: 48, color: grey),

                          SizedBox(height: 12),

                          Text(
                            'Aucun trajet disponible',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: dark,
                            ),
                          ),

                          SizedBox(height: 8),

                          Text(
                            'Essayez de modifier vos filtres.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: grey),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredTrips.map(
                      (trip) => tripCard(
                        time: trip['time'],
                        price: "${trip['price']} DT",
                        driver: trip['driver'],
                        rating: trip['rating'],
                        places: trip['places'],
                        publishedTrip: trip['trip'],
                      ),
                    ),
                ],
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
          onTap: navigateTo,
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
