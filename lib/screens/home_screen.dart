import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'search_screen.dart';
import 'my_trips_screen.dart';
import 'publish_trip_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';
import 'conversations_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  final departureController = TextEditingController();
  final destinationController = TextEditingController();
  final dateController = TextEditingController();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> tripsStream;

  @override
  void initState() {
    super.initState();

    tripsStream = FirebaseFirestore.instance
        .collection('trips')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  bool isAvailable(Map<String, dynamic> data) {
    if (data['driverId'] == FirebaseAuth.instance.currentUser?.uid) {
      return false;
    }

    final places = data['places'];
    final reserved = data['reservedPlaces'] ?? 0;

    if (places is! num || reserved is! num || places <= reserved) {
      return false;
    }

    final date = data['date'];
    final time = data['time'];

    if (date is! String || time is! String) {
      return false;
    }

    final d = date.split('/');
    final t = time.split(':');

    if (d.length != 3 || t.length != 2) {
      return false;
    }

    final values = [...d, ...t].map(int.tryParse).toList();

    if (values.any((v) => v == null)) {
      return false;
    }

    final departure = DateTime(
      values[2]!,
      values[1]!,
      values[0]!,
      values[3]!,
      values[4]!,
    );

    return departure.isAfter(DateTime.now()) &&
        data['departure'] is String &&
        data['destination'] is String &&
        data['price'] is num;
  }

  Widget availableTrips() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: tripsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Impossible de charger les trajets.',
            style: TextStyle(color: grey),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final trips = snapshot.data!.docs
            .map((doc) => doc.data())
            .where(isAvailable)
            .take(3)
            .toList();

        if (trips.isEmpty) {
          return const Text(
            'Aucun trajet disponible pour le moment.',
            style: TextStyle(color: grey),
          );
        }

        return Column(
          children: trips.map((trip) {
            return popularTrip(
              trip['departure'] as String,
              trip['destination'] as String,
              '${(trip['price'] as num).toStringAsFixed(2)} DT',
              trip['date'] as String,
            );
          }).toList(),
        );
      },
    );
  }

  @override
  void dispose() {
    departureController.dispose();
    destinationController.dispose();
    dateController.dispose();
    super.dispose();
  }

  Future<void> selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      setState(() {
        dateController.text = '${date.day}/${date.month}/${date.year}';
      });
    }
  }

  Widget searchField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool isDate = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: dark,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 44,
          child: TextField(
            controller: controller,
            readOnly: isDate,
            onTap: isDate ? selectDate : null,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: grey, fontSize: 14),
              prefixIcon: Icon(icon, color: blue, size: 20),
              filled: true,
              fillColor: background,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: border),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget popularTrip(
    String departure,
    String destination,
    String price,
    String date,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SearchScreen(
              departure: departure,
              destination: destination,
              date: date,
            ),
          ),
        );
      },
      child: Container(
        height: 64,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            const Icon(Icons.directions_car_outlined, color: blue, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$departure → $destination',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: dark,
                ),
              ),
            ),
            Text(
              price,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: blue,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: grey, size: 20),
          ],
        ),
      ),
    );
  }

  void comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité bientôt disponible')),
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'CoVoiturage',
                          style: TextStyle(
                            color: blue,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      // Notifications
                      IconButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NotificationsScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.notifications_none, color: dark),
                      ),

                      // Profil
                      IconButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ProfileScreen(),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.account_circle_outlined,
                          color: dark,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Bonjour ! 👋',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Où souhaitez-vous aller ?',
                    style: TextStyle(fontSize: 16, color: grey),
                  ),

                  const SizedBox(height: 20),

                  // Carte de recherche
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      children: [
                        searchField(
                          label: 'Départ',
                          hint: 'Ville de départ',
                          icon: Icons.my_location,
                          controller: departureController,
                        ),

                        const SizedBox(height: 10),

                        searchField(
                          label: 'Destination',
                          hint: 'Ville de destination',
                          icon: Icons.location_on_outlined,
                          controller: destinationController,
                        ),

                        const SizedBox(height: 10),

                        searchField(
                          label: 'Date',
                          hint: 'Choisir une date',
                          icon: Icons.calendar_today_outlined,
                          controller: dateController,
                          isDate: true,
                        ),

                        const SizedBox(height: 14),

                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: () {
                              final departure = departureController.text.trim();

                              final destination = destinationController.text
                                  .trim();

                              final date = dateController.text.trim();

                              if (departure.isEmpty ||
                                  destination.isEmpty ||
                                  date.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Veuillez remplir tous les champs.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (departure.toLowerCase() ==
                                  destination.toLowerCase()) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Le départ et la destination doivent être différents.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SearchScreen(
                                    departure: departure,
                                    destination: destination,
                                    date: date,
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: blue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Rechercher',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Bouton proposer un trajet
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PublishTripScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text(
                        'Proposer un trajet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: blue,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: blue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Trajets disponibles depuis Firebase
                  const Text(
                    'Trajets disponibles',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),

                  const SizedBox(height: 12),

                  availableTrips(),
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
          onTap: (index) {
            if (index == 1) {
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
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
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
