import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'my_trips_screen.dart';
import 'map_screen.dart';
import 'conversations_screen.dart';
import 'review_store.dart';
import 'eco_calculator.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const red = Color(0xFFDC2626);
  static const gold = Color(0xFFF59E0B);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  String name = FirebaseAuth.instance.currentUser?.displayName ?? 'Utilisateur';

  String email = FirebaseAuth.instance.currentUser?.email ?? '';

  String publishedCount = '...';
  String reservationCount = '...';
  String completedCount = '...';
  String distanceCount = '...';
  String co2Count = '...';

  int unknownDistances = 0;
  bool hasStatisticsError = false;

  bool smoking = false;
  bool animals = true;
  bool luggage = true;

  List<TripReview> reviews = [];

  bool isLoadingReviews = true;
  bool hasReviewError = false;

  double get averageRating => ReviewStore.averageRating(reviews);

  String get reviewCountLabel =>
      reviews.length == 1 ? '1 avis reçu' : '${reviews.length} avis reçus';

  @override
  void initState() {
    super.initState();
    refreshProfile();
  }

  Future<void> loadReviews() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null || !mounted) return;

    setState(() {
      isLoadingReviews = true;
      hasReviewError = false;
    });

    try {
      final result = await ReviewStore.loadReviews(uid);

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) {
        return;
      }

      setState(() {
        reviews = result;
        isLoadingReviews = false;
      });
    } catch (e) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) {
        return;
      }

      setState(() {
        isLoadingReviews = false;
        hasReviewError = true;
      });

      debugPrint('Erreur avis : $e');
    }
  }

  // Statistiques Firebase et impact écologique

  Future<void> loadStatistics() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || !mounted) return;

    setState(() {
      hasStatisticsError = false;
    });

    try {
      final db = FirebaseFirestore.instance;

      final trips = await db
          .collection('trips')
          .where('driverId', isEqualTo: user.uid)
          .get();

      final reservations = await db
          .collection('reservations')
          .where('passengerId', isEqualTo: user.uid)
          .get();

      int completed = 0;
      int unavailable = 0;

      double totalDistance = 0;
      double totalCo2 = 0;

      final countedTrips = <String>{};

      // Trajets terminés en tant que conducteur

      for (final doc in trips.docs) {
        final data = doc.data();

        if (data['status'] != 'completed') continue;

        if (!countedTrips.add(doc.id)) continue;

        completed++;

        final departure = data['departure'] as String? ?? '';

        final destination = data['destination'] as String? ?? '';

        final passengers = (data['reservedPlaces'] as num?)?.toInt() ?? 0;

        final distance = EcoCalculator.distanceKm(departure, destination);

        if (distance == null) {
          unavailable++;
          continue;
        }

        totalDistance += distance;

        totalCo2 +=
            EcoCalculator.estimatedCo2Saved(
              departure: departure,
              destination: destination,
              passengers: passengers,
            ) ??
            0.0;
      }

      // Trajets terminés en tant que passager

      for (final doc in reservations.docs) {
        final reservation = doc.data();

        if (reservation['status'] != 'Confirmée') {
          continue;
        }

        final tripId = reservation['tripId'] as String?;

        if (tripId == null || tripId.isEmpty) continue;

        if (countedTrips.contains(tripId)) continue;

        final tripDoc = await db.collection('trips').doc(tripId).get();

        final trip = tripDoc.data();

        if (trip == null) continue;

        if (trip['status'] != 'completed') continue;

        if (!countedTrips.add(tripId)) continue;

        completed++;

        final departure = trip['departure'] as String? ?? '';

        final destination = trip['destination'] as String? ?? '';

        final distance = EcoCalculator.distanceKm(departure, destination);

        if (distance == null) {
          unavailable++;
          continue;
        }

        totalDistance += distance;

        // Contribution personnelle du passager :
        // une voiture individuelle potentiellement évitée.

        totalCo2 +=
            EcoCalculator.estimatedCo2Saved(
              departure: departure,
              destination: destination,
              passengers: 1,
            ) ??
            0.0;
      }

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      setState(() {
        publishedCount = trips.docs.length.toString();

        reservationCount = reservations.docs.length.toString();

        completedCount = completed.toString();

        unknownDistances = unavailable;

        final allDistancesUnknown = completed > 0 && unavailable == completed;

        distanceCount = allDistancesUnknown
            ? 'N/D'
            : '${totalDistance.toStringAsFixed(1)} km';

        co2Count = allDistancesUnknown
            ? 'N/D'
            : '${totalCo2.toStringAsFixed(2)} kg';
      });
    } catch (e) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      setState(() {
        publishedCount = 'N/D';
        reservationCount = 'N/D';
        completedCount = 'N/D';
        distanceCount = 'N/D';
        co2Count = 'N/D';
        unknownDistances = 0;
        hasStatisticsError = true;
      });

      debugPrint('Erreur statistiques : $e');
    }
  }

  Future<void> loadPreferences() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (!mounted ||
          data == null ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      setState(() {
        smoking = data['smoking'] as bool? ?? false;
        animals = data['animals'] as bool? ?? true;
        luggage = data['luggage'] as bool? ?? true;
      });
    } on FirebaseException catch (e) {
      debugPrint('Erreur de chargement : ${e.message}');
    }
  }

  Future<void> refreshProfile() async {
    await Future.wait([loadPreferences(), loadStatistics(), loadReviews()]);
  }

  Future<void> openScreen(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

    if (mounted && FirebaseAuth.instance.currentUser != null) {
      await refreshProfile();
    }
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

  // Modification du profil

  Future<void> editProfile() async {
    String newName = name;
    String newEmail = email;

    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Modifier mon profil'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: name,
                    decoration: const InputDecoration(
                      labelText: 'Nom complet',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      newName = value.trim();
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Veuillez saisir votre nom';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Adresse e-mail',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      newEmail = value.trim();
                    },
                    validator: (value) {
                      if (value == null ||
                          !RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(value.trim())) {
                        return 'Adresse e-mail invalide';
                      }

                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      if (newEmail != email) {
        notify('La modification de l’e-mail nécessite une vérification.');
        return;
      }

      await user.updateDisplayName(newName);

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': newName,
        'email': email,
      }, SetOptions(merge: true));

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      setState(() {
        name = newName;
      });

      notify('Profil modifié avec succès');
    } on FirebaseException catch (e) {
      notify(e.message ?? 'Erreur de modification');
    }
  }

  // Préférences

  Future<void> editPreferences() async {
    bool newSmoking = smoking;
    bool newAnimals = animals;
    bool newLuggage = luggage;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text('Mes préférences'),
              content: SizedBox(
                width: 310,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Fumeurs autorisés'),
                        value: newSmoking,
                        activeThumbColor: blue,
                        onChanged: (value) {
                          setDialogState(() {
                            newSmoking = value;
                          });
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Animaux acceptés'),
                        value: newAnimals,
                        activeThumbColor: blue,
                        onChanged: (value) {
                          setDialogState(() {
                            newAnimals = value;
                          });
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Bagages acceptés'),
                        value: newLuggage,
                        activeThumbColor: blue,
                        onChanged: (value) {
                          setDialogState(() {
                            newLuggage = value;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'smoking': newSmoking,
        'animals': newAnimals,
        'luggage': newLuggage,
      }, SetOptions(merge: true));

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      setState(() {
        smoking = newSmoking;
        animals = newAnimals;
        luggage = newLuggage;
      });

      notify('Préférences enregistrées');
    } on FirebaseException catch (e) {
      notify(e.message ?? 'Erreur de sauvegarde');
    }
  }

  // Déconnexion

  Future<void> logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Déconnexion'),
          content: const Text('Voulez-vous vraiment vous déconnecter ?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Se déconnecter', style: TextStyle(color: red)),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      try {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;

        Navigator.of(context).popUntil((route) => route.isFirst);
      } on FirebaseException catch (e) {
        notify(e.message ?? 'Erreur de déconnexion');
      }
    }
  }

  // Étoiles

  Widget ratingStars(double rating, {double size = 20}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final value = rating - index;

        return Icon(
          value >= 1
              ? Icons.star_rounded
              : value >= 0.5
              ? Icons.star_half_rounded
              : Icons.star_border_rounded,
          color: gold,
          size: size,
        );
      }),
    );
  }

  Widget ratingSummary() {
    if (isLoadingReviews) {
      return const Text(
        'Chargement des avis...',
        style: TextStyle(fontSize: 12, color: grey),
      );
    }

    if (hasReviewError) {
      return const Text(
        'Avis indisponibles',
        style: TextStyle(fontSize: 12, color: grey),
      );
    }

    if (reviews.isEmpty) {
      return const Row(
        children: [
          Icon(Icons.star_border_rounded, color: gold, size: 20),
          SizedBox(width: 5),
          Text('Aucun avis', style: TextStyle(fontSize: 12, color: grey)),
        ],
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.star_rounded, color: gold, size: 20),
        Text(
          '${averageRating.toStringAsFixed(1)}/5',
          style: const TextStyle(
            color: dark,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '(${reviews.length} avis)',
          style: const TextStyle(color: grey, fontSize: 12),
        ),
      ],
    );
  }

  // Informations personnelles

  Widget profileCard() {
    return card(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFDBEAFE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_outline, color: blue, size: 34),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: const TextStyle(fontSize: 13, color: grey),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Passager et conducteur',
                      style: TextStyle(
                        fontSize: 12,
                        color: blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ratingSummary(),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton(
              onPressed: editProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: blue,
                side: const BorderSide(color: blue),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Modifier mon profil',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Cartes de statistiques

  Widget statCard({
    required IconData icon,
    required String value,
    required String label,
    Color color = blue,
  }) {
    return Expanded(
      child: Container(
        height: 108,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color == green ? green : dark,
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Impact écologique

  Widget ecoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.eco_outlined, color: green, size: 26),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mon impact écologique',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: green,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              statCard(
                icon: Icons.route_outlined,
                value: distanceCount,
                label: 'Distance estimée',
                color: green,
              ),
              const SizedBox(width: 12),
              statCard(
                icon: Icons.eco_outlined,
                value: co2Count,
                label: 'CO₂ évité estimé',
                color: green,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Calcul basé sur vos trajets terminés.',
            style: TextStyle(
              fontSize: 12,
              color: dark,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Distances approximatives et hypothèse de '
            '150 g de CO₂/km par voiture individuelle '
            'potentiellement évitée.',
            style: TextStyle(fontSize: 11, color: grey, height: 1.5),
          ),
          if (unknownDistances > 0) ...[
            const SizedBox(height: 8),
            Text(
              '$unknownDistances trajet(s) sans distance '
              'disponible : résultats partiels.',
              style: const TextStyle(color: grey, fontSize: 12),
            ),
          ],
          if (hasStatisticsError) ...[
            const SizedBox(height: 8),
            const Text(
              'Impossible de charger les statistiques.',
              style: TextStyle(color: red, fontSize: 12),
            ),
            TextButton(
              onPressed: loadStatistics,
              child: const Text('Réessayer'),
            ),
          ],
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: showEcoInformation,
            icon: const Icon(Icons.info_outline, size: 18),
            label: const Text('Comment est-ce calculé ?'),
            style: TextButton.styleFrom(
              foregroundColor: green,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> showEcoInformation() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Calcul écologique'),
          content: const SingleChildScrollView(
            child: Text(
              'Les distances sont estimées à partir '
              'des coordonnées des villes, avec un '
              'coefficient routier de 1,25.\n\n'
              'Le facteur utilisé est de 0,150 kg '
              'de CO₂ par kilomètre.\n\n'
              'Conducteur : distance × facteur CO₂ '
              '× nombre de places réservées.\n\n'
              'Passager : distance × facteur CO₂ '
              'pour une voiture individuelle évitée.\n\n'
              'Ces estimations supposent que les '
              'passagers auraient autrement utilisé '
              'une voiture individuelle. Les trajets '
              'terminés sont déclarés par le conducteur.\n\n'
              'Les résultats ne sont pas des mesures '
              'GPS ni des économies de CO₂ vérifiées. '
              'Les contributions conducteur et passager '
              'ne doivent pas être additionnées pour '
              'calculer un total global.',
              style: TextStyle(fontSize: 14, height: 1.5),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  // Date des avis

  String formatReviewDate(DateTime? date) {
    if (date == null) {
      return 'Date non disponible';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Widget reviewCard(TripReview review) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFFDBEAFE),
                child: Icon(Icons.person_outline, color: blue, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Participant au trajet',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: dark,
                      ),
                    ),
                    Text(
                      formatReviewDate(review.createdAt),
                      style: const TextStyle(fontSize: 11, color: grey),
                    ),
                  ],
                ),
              ),
              Text(
                '${review.rating}/5',
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ratingStars(review.rating.toDouble(), size: 22),
          const SizedBox(height: 8),
          Text(
            review.comment.isEmpty ? 'Aucun commentaire.' : review.comment,
            style: const TextStyle(fontSize: 14, color: dark, height: 1.4),
          ),
        ],
      ),
    );
  }

  // Fenêtre Mes avis

  Future<void> showMyReviews() async {
    await loadReviews();

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Mes avis',
            textAlign: TextAlign.center,
            style: TextStyle(color: dark, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 310,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasReviewError) ...[
                    const Icon(Icons.error_outline, color: red, size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'Impossible de charger vos avis.',
                      textAlign: TextAlign.center,
                    ),
                  ] else if (reviews.isEmpty) ...[
                    const Icon(
                      Icons.star_border_rounded,
                      color: gold,
                      size: 60,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Vous n’avez pas encore reçu d’avis.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Les participants pourront vous noter '
                      'après la fin de vos trajets.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: grey),
                    ),
                  ] else ...[
                    Text(
                      '${averageRating.toStringAsFixed(1)}/5',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ratingStars(averageRating, size: 30),
                    const SizedBox(height: 8),
                    Text(
                      reviewCountLabel,
                      style: const TextStyle(fontSize: 14, color: grey),
                    ),
                    const SizedBox(height: 20),
                    for (final review in reviews) reviewCard(review),
                  ],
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
        );
      },
    );
  }

  Widget settingRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = dark,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: grey, size: 20),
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
            child: RefreshIndicator(
              color: blue,
              onRefresh: refreshProfile,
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
                          onPressed: refreshProfile,
                          icon: const Icon(
                            Icons.account_circle_outlined,
                            color: blue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Mon profil',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Gérez vos informations personnelles.',
                      style: TextStyle(fontSize: 14, color: grey),
                    ),
                    const SizedBox(height: 20),

                    profileCard(),

                    const SizedBox(height: 20),
                    const Text(
                      'Mes statistiques',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        statCard(
                          icon: Icons.directions_car_outlined,
                          value: publishedCount,
                          label: 'Publications',
                        ),
                        const SizedBox(width: 12),
                        statCard(
                          icon: Icons.event_available_outlined,
                          value: reservationCount,
                          label: 'Réservations',
                        ),
                        const SizedBox(width: 12),
                        statCard(
                          icon: Icons.check_circle_outline,
                          value: completedCount,
                          label: 'Terminés',
                          color: green,
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    ecoCard(),

                    const SizedBox(height: 24),

                    const Text(
                      'Mes évaluations',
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
                          if (isLoadingReviews)
                            const CircularProgressIndicator()
                          else if (hasReviewError) ...[
                            const Icon(
                              Icons.error_outline,
                              color: grey,
                              size: 36,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Avis indisponibles',
                              style: TextStyle(color: grey),
                            ),
                          ] else ...[
                            Text(
                              reviews.isEmpty
                                  ? 'Non noté'
                                  : '${averageRating.toStringAsFixed(1)}/5',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: dark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ratingStars(averageRating, size: 28),
                            const SizedBox(height: 8),
                            Text(
                              reviews.isEmpty
                                  ? 'Aucun avis reçu'
                                  : reviewCountLabel,
                              style: const TextStyle(fontSize: 13, color: grey),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: isLoadingReviews
                                  ? null
                                  : showMyReviews,
                              icon: const Icon(Icons.star_outline),
                              label: const Text('Voir mes avis'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: blue,
                                side: const BorderSide(color: blue),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    const Text(
                      'Paramètres',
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
                          settingRow(
                            icon: Icons.settings_outlined,
                            label: 'Mes préférences',
                            onTap: editPreferences,
                          ),
                          const Divider(color: border),
                          settingRow(
                            icon: Icons.star_outline,
                            label: 'Mes avis',
                            onTap: showMyReviews,
                          ),
                          const Divider(color: border),
                          settingRow(
                            icon: Icons.logout,
                            label: 'Déconnexion',
                            color: red,
                            onTap: logout,
                          ),
                        ],
                      ),
                    ),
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
          currentIndex: 4,
          selectedItemColor: blue,
          unselectedItemColor: grey,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          onTap: (index) {
            if (index == 0) {
              Navigator.popUntil(context, (route) => route.isFirst);
            } else if (index == 1) {
              openScreen(const MyTripsScreen());
            } else if (index == 2) {
              openScreen(const MapScreen());
            } else if (index == 3) {
              openScreen(const ConversationsScreen());
            } else if (index == 4) {
              refreshProfile();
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
