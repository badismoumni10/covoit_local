import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'trip_store.dart';
import 'trip_details_screen.dart';
import 'my_trips_screen.dart';
import 'conversations_screen.dart';
import 'profile_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  String? selectedCity;
  bool isLoading = true;
  bool hasLoadingError = false;

  final Map<String, LatLng> cities = {
    'Tunis': const LatLng(36.8065, 10.1815),
    'Nabeul': const LatLng(36.4561, 10.7376),
    'Hammamet': const LatLng(36.4000, 10.6167),
    'Grombalia': const LatLng(36.6111, 10.5011),
    'Sousse': const LatLng(35.8256, 10.6369),
    'Monastir': const LatLng(35.7643, 10.8113),
    'Mahdia': const LatLng(35.5047, 11.0622),
    'Sfax': const LatLng(34.7406, 10.7603),
    'Bizerte': const LatLng(37.2744, 9.8739),
    'Kairouan': const LatLng(35.6781, 10.0963),
    'Kelibia': const LatLng(36.8475, 11.0939),
    'Beja': const LatLng(36.7256, 9.1817),
    'Jendouba': const LatLng(36.5011, 8.7802),
    'Gabes': const LatLng(33.8815, 10.0982),
    'Gafsa': const LatLng(34.425, 8.7842),
    'Ariana': const LatLng(36.8625, 10.1956),
    'Ben Arous': const LatLng(36.7531, 10.2189),
    'Manouba': const LatLng(36.8101, 10.0956),
  };

  @override
  void initState() {
    super.initState();
    refreshTrips();
  }

  Future<void> refreshTrips() async {
    setState(() {
      isLoading = true;
      hasLoadingError = false;
    });

    try {
      await TripStore.loadTrips();
    } catch (e) {
      if (!mounted) return;
      setState(() => hasLoadingError = true);
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  String normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('à', 'a');
  }

  List<PublishedTrip> get availableTrips {
    return TripStore.publications
        .where((trip) => trip.availablePlaces > 0)
        .toList();
  }

  List<PublishedTrip> tripsForCity(String city) {
    return availableTrips.where((trip) {
      return normalize(trip.departure) == normalize(city) ||
          normalize(trip.destination) == normalize(city);
    }).toList();
  }

  List<PublishedTrip> get displayedTrips {
    final city = selectedCity;
    return city == null ? availableTrips : tripsForCity(city);
  }

  void comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité bientôt disponible')),
    );
  }

  void openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  Future<void> openTrip(PublishedTrip trip) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TripDetailsScreen(
          departure: trip.departure,
          destination: trip.destination,
          date: trip.date,
          driver: trip.driverName ?? 'Conducteur',
          rating: 'Non noté',
          departureTime: trip.time,
          arrivalTime: 'Non précisée',
          duration: 'Non précisée',
          vehicle: 'Véhicule non renseigné',
          price: trip.price,
          availablePlaces: trip.availablePlaces,
          publishedTrip: trip,
        ),
      ),
    );

    if (mounted) {
      await refreshTrips();
    }
  }

  Widget mapCard() {
    return Container(
      height: 380,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          options: const MapOptions(
            initialCenter: LatLng(36.10, 10.30),
            initialZoom: 7.5,
            minZoom: 5,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.covoit_local',
            ),
            MarkerLayer(
              markers: [
                for (final entry in cities.entries)
                  if (tripsForCity(entry.key).isNotEmpty)
                    Marker(
                      point: entry.value,
                      width: 100,
                      height: 65,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedCity = entry.key;
                          });
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: selectedCity == entry.key
                                    ? Colors.green
                                    : blue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 23,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '${entry.key} (${tripsForCity(entry.key).length})',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: dark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
            const SimpleAttributionWidget(
              source: Text('© OpenStreetMap contributors'),
            ),
          ],
        ),
      ),
    );
  }

  Widget tripCard(PublishedTrip trip) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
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
              Text(
                '${trip.price.toStringAsFixed(1)} DT',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${trip.date} · ${trip.time}',
            style: const TextStyle(color: grey),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.account_circle_outlined, color: blue),
              const SizedBox(width: 8),
              Expanded(child: Text(trip.driverName ?? 'Conducteur')),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${trip.availablePlaces} place(s) libre(s)',
            style: const TextStyle(
              color: Color(0xFF16A34A),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => openTrip(trip),
              style: ElevatedButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Voir le trajet'),
            ),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'CoVoiturage',
                      style: TextStyle(
                        color: blue,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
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
                'Carte interactive',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: dark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Explorez les trajets disponibles.',
                style: TextStyle(color: grey),
              ),
              const SizedBox(height: 20),

              if (isLoading)
                const Center(child: CircularProgressIndicator())
              else if (hasLoadingError)
                Center(
                  child: Column(
                    children: [
                      const Text('Impossible de charger les trajets.'),
                      TextButton(
                        onPressed: refreshTrips,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              else ...[
                mapCard(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedCity ?? 'Tous les trajets',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: refreshTrips,
                      icon: const Icon(Icons.refresh, color: blue),
                    ),
                    if (selectedCity != null)
                      TextButton(
                        onPressed: () {
                          setState(() => selectedCity = null);
                        },
                        child: const Text('Tous'),
                      ),
                  ],
                ),
                Text(
                  '${displayedTrips.length} trajet(s) disponible(s)',
                  style: const TextStyle(color: grey),
                ),
                const SizedBox(height: 12),
                if (displayedTrips.isEmpty)
                  const Center(child: Text('Aucun trajet disponible.')),
                for (final trip in displayedTrips) tripCard(trip),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        currentIndex: 2,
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
              MaterialPageRoute(builder: (_) => const MyTripsScreen()),
            );
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ConversationsScreen()),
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
    );
  }
}
