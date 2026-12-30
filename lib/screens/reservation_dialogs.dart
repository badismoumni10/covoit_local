import 'package:flutter/material.dart';
import 'my_trips_screen.dart';
import 'reservation_store.dart';
import 'trip_store.dart';

class ReservationDialogs {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const red = Color(0xFFDC2626);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  static bool isProcessing = false;

  // Confirmation de réservation
  static Future<void> showConfirmation(
    BuildContext context, {
    required int places,
    String departure = 'Tunis',
    String destination = 'Nabeul',
    String date = '16 déc. 2026',
    String departureTime = '08:00',
    String driver = 'Badis M.',
    double total = 8,
    PublishedTrip? publishedTrip,
    String paymentMethod = 'cash',
    String paymentStatus = 'pending_cash',
  }) async {
    if (isProcessing) return;

    isProcessing = true;

    try {
      final success = await ReservationStore.addToFirebase(
        Reservation(
          route: '$departure → $destination',
          date: '$date · $departureTime',
          driver: driver,
          places: places,
          total: total,
          trip: publishedTrip,
          paymentMethod: paymentMethod,
          paymentStatus: paymentStatus,
        ),
      );

      if (!context.mounted) return;

      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Trajet indisponible, déjà réservé ou réservation non autorisée.',
            ),
          ),
        );
        return;
      }

      final simulated = paymentMethod == 'simulated_card';

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.all(24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 342),
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0xFFDCFCE7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_outline,
                        color: green,
                        size: 36,
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Réservation confirmée !',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      simulated
                          ? 'Paiement simulé accepté. Votre réservation a été enregistrée. Aucun débit réel.'
                          : 'Votre réservation a été enregistrée avec succès.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: grey),
                    ),

                    const SizedBox(height: 20),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$departure → $destination',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: dark,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            '$date · $departureTime · $places place(s)',
                            style: const TextStyle(fontSize: 12, color: grey),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            driver,
                            style: const TextStyle(fontSize: 14, color: dark),
                          ),

                          const Divider(color: border),

                          Text(
                            simulated
                                ? 'Carte bancaire — simulation'
                                : 'Paiement en espèces',
                            style: const TextStyle(fontSize: 13, color: grey),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            simulated
                                ? 'Simulation acceptée'
                                : 'À payer au conducteur',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: simulated ? green : blue,
                            ),
                          ),

                          const Divider(color: border),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Montant total',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: dark,
                                ),
                              ),

                              Text(
                                '${total.toStringAsFixed(2)} DT',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: blue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);

                          if (!context.mounted) return;

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MyTripsScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Voir mes trajets',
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
          );
        },
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’enregistrer la réservation.'),
        ),
      );
    } finally {
      isProcessing = false;
    }
  }

  // Champ de démonstration
  static Widget paymentField({
    required String label,
    required String value,
    IconData? icon,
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

        Container(
          width: double.infinity,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: grey, size: 20),
                const SizedBox(width: 8),
              ],

              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 14, color: grey),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Paiement en ligne simulé
  static Future<void> showPayment(
    BuildContext context, {
    required int places,
    required double total,
    String departure = 'Tunis',
    String destination = 'Nabeul',
    String date = '16 déc. 2026',
    String departureTime = '08:00',
    String driver = 'Badis M.',
    PublishedTrip? publishedTrip,
  }) async {
    if (isProcessing) return;

    bool? paid;

    isProcessing = true;

    try {
      paid = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.all(24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 342),
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Paiement simulé',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: dark,
                            ),
                          ),
                        ),

                        IconButton(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                          },
                          icon: const Icon(Icons.close, color: grey),
                        ),
                      ],
                    ),

                    const Row(
                      children: [
                        Icon(Icons.credit_card, color: blue, size: 22),

                        SizedBox(width: 8),

                        Expanded(
                          child: Text(
                            'Carte bancaire de démonstration',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: blue,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: const Text(
                        'Mode TEST : aucun argent réel ne sera débité. Les données de carte sont fictives.',
                        style: TextStyle(fontSize: 12, color: grey),
                      ),
                    ),

                    const SizedBox(height: 16),

                    paymentField(
                      label: 'Titulaire de la carte',
                      value: 'Utilisateur Test',
                    ),

                    const SizedBox(height: 16),

                    paymentField(
                      label: 'Numéro de carte fictif',
                      value: '4242 4242 4242 4242',
                      icon: Icons.credit_card,
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: paymentField(
                            label: 'Expiration',
                            value: '12/30',
                          ),
                        ),

                        const SizedBox(width: 16),

                        Expanded(
                          child: paymentField(
                            label: 'CVV fictif',
                            value: '123',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Montant total',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: dark,
                            ),
                          ),
                        ),

                        Text(
                          '${total.toStringAsFixed(2)} DT',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: blue,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(dialogContext, true);
                        },
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text(
                          'Simuler un paiement accepté',
                          style: TextStyle(fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(dialogContext, false);
                        },
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text(
                          'Simuler un paiement refusé',
                          style: TextStyle(fontSize: 13),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: red,
                          side: const BorderSide(color: red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } finally {
      isProcessing = false;
    }

    if (!context.mounted) return;

    // Annulation du dialogue
    if (paid == null) return;

    // Paiement refusé : aucune réservation créée
    if (paid == false) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            icon: const Icon(Icons.cancel_outlined, color: red, size: 48),
            title: const Text('Paiement simulé refusé'),
            content: const Text(
              'La transaction de démonstration a été refusée. '
              'Aucune réservation n’a été enregistrée. '
              'Vous pouvez réessayer.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Réessayer', style: TextStyle(color: blue)),
              ),
            ],
          );
        },
      );

      return;
    }

    // Paiement simulé accepté : réservation Firebase
    await showConfirmation(
      context,
      places: places,
      departure: departure,
      destination: destination,
      date: date,
      departureTime: departureTime,
      driver: driver,
      total: total,
      publishedTrip: publishedTrip,
      paymentMethod: 'simulated_card',
      paymentStatus: 'simulated_success',
    );
  }
}
