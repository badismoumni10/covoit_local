import 'package:flutter/material.dart';
import 'reservation_dialogs.dart';
import 'my_trips_screen.dart';
import 'trip_store.dart';
import 'conversations_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';

class ReservationScreen extends StatefulWidget {
  final String driver;
  final String departure;
  final String destination;
  final String departureTime;
  final String arrivalTime;
  final String date;
  final int availablePlaces;
  final double pricePerPlace;
  final PublishedTrip? publishedTrip;

  const ReservationScreen({
    super.key,
    this.driver = 'Badis M.',
    this.departure = 'Tunis',
    this.destination = 'Nabeul',
    this.departureTime = '08:00',
    this.arrivalTime = '09:15',
    this.date = '16 déc. 2026',
    this.availablePlaces = 2,
    this.pricePerPlace = 8,
    this.publishedTrip,
  });

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  int places = 1;

  bool onlinePayment = false;
  bool isSubmitting = false;

  int get availablePlaces =>
      widget.publishedTrip?.availablePlaces ?? widget.availablePlaces;

  double get pricePerPlace => widget.pricePerPlace;

  double get total => places * pricePerPlace;

  void comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité bientôt disponible')),
    );
  }

  void openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  void navigateTo(int index) {
    if (isSubmitting) return;

    switch (index) {
      case 0:
        Navigator.popUntil(context, (route) => route.isFirst);
        break;

      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MyTripsScreen()),
        );
        break;

      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MapScreen()),
        );
        break;

      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ConversationsScreen()),
        );
        break;

      case 4:
        openProfile();
        break;
    }
  }

  // Confirmation de la réservation

  Future<void> confirmReservation() async {
    if (isSubmitting || places <= 0 || places > availablePlaces) {
      return;
    }

    if (widget.publishedTrip?.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce trajet est indisponible.')),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      if (onlinePayment) {
        await ReservationDialogs.showPayment(
          context,
          places: places,
          total: total,
          departure: widget.departure,
          destination: widget.destination,
          date: widget.date,
          departureTime: widget.departureTime,
          driver: widget.driver,
          publishedTrip: widget.publishedTrip,
        );
      } else {
        await ReservationDialogs.showConfirmation(
          context,
          places: places,
          total: total,
          departure: widget.departure,
          destination: widget.destination,
          date: widget.date,
          departureTime: widget.departureTime,
          driver: widget.driver,
          publishedTrip: widget.publishedTrip,
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur est survenue. Veuillez réessayer.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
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

  Widget quantityButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 34,
      height: 34,
      child: OutlinedButton(
        onPressed: isSubmitting ? null : onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: blue,
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Icon(icon, size: 18),
      ),
    );
  }

  Widget paymentOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isOnline,
  }) {
    final selected = onlinePayment == isOnline;

    return InkWell(
      onTap: isSubmitting
          ? null
          : () {
              setState(() {
                onlinePayment = isOnline;
              });
            },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: blue, size: 24),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: dark,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: grey),
                  ),
                ],
              ),
            ),

            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? blue : grey,
              size: 22,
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
                      Expanded(
                        child: GestureDetector(
                          onTap: isSubmitting
                              ? null
                              : () {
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
                        onPressed: isSubmitting ? null : comingSoon,
                        icon: const Icon(Icons.notifications_none, color: dark),
                      ),

                      IconButton(
                        onPressed: isSubmitting ? null : openProfile,
                        icon: const Icon(
                          Icons.account_circle_outlined,
                          color: dark,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Réservation',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Vérifiez les détails de votre réservation',
                    style: TextStyle(fontSize: 14, color: grey),
                  ),

                  const SizedBox(height: 20),

                  // Récapitulatif du trajet
                  card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Récapitulatif du trajet',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: dark,
                          ),
                        ),

                        const SizedBox(height: 12),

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
                          '${widget.date} · ${widget.departureTime} – ${widget.arrivalTime}',
                          style: const TextStyle(fontSize: 13, color: grey),
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            const Icon(
                              Icons.person_outline,
                              color: blue,
                              size: 20,
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: Text(
                                widget.driver,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: dark,
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            Text(
                              '$pricePerPlace DT / place',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: blue,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Nombre de places
                  card(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Nombre de places',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: dark,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text(
                                '$availablePlaces places disponibles',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: green,
                                ),
                              ),
                            ],
                          ),
                        ),

                        quantityButton(
                          icon: Icons.remove,
                          onPressed: places > 1
                              ? () {
                                  setState(() {
                                    places--;
                                  });
                                }
                              : null,
                        ),

                        SizedBox(
                          width: 30,
                          child: Text(
                            '$places',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: dark,
                            ),
                          ),
                        ),

                        quantityButton(
                          icon: Icons.add,
                          onPressed: places < availablePlaces
                              ? () {
                                  setState(() {
                                    places++;
                                  });
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Mode de paiement
                  card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mode de paiement',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: dark,
                          ),
                        ),

                        const SizedBox(height: 8),

                        paymentOption(
                          title: 'Paiement en espèces',
                          subtitle: 'À payer au conducteur',
                          icon: Icons.account_balance_wallet_outlined,
                          isOnline: false,
                        ),

                        const Divider(color: border),

                        paymentOption(
                          title: 'Paiement en ligne simulé',
                          subtitle: 'Mode démonstration — aucun débit réel',
                          icon: Icons.credit_card,
                          isOnline: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Montant total
                  card(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Montant total',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: dark,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                '$places ${places == 1 ? "place" : "places"} × $pricePerPlace DT',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: grey,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Text(
                          '${total.toStringAsFixed(2)} DT',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: blue,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Confirmer la réservation
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed:
                          isSubmitting ||
                              places > availablePlaces ||
                              availablePlaces <= 0
                          ? null
                          : confirmReservation,

                      style: ElevatedButton.styleFrom(
                        backgroundColor: blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),

                      child: isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Confirmer la réservation',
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
