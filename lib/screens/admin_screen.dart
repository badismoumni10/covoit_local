import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const red = Color(0xFFDC2626);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  final db = FirebaseFirestore.instance;

  bool isLoading = true;
  bool isAuthorized = false;
  bool hasError = false;
  bool isDeleting = false;

  List<QueryDocumentSnapshot<Map<String, dynamic>>> users = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> trips = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> reservations = [];

  final List<String> days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

  List<int> activity = List.filled(7, 0);

  int get reservedPlacesCount {
    return reservations.fold<int>(
      0,
      (total, doc) => total + ((doc.data()['places'] as num?)?.toInt() ?? 0),
    );
  }

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    setState(() {
      isLoading = true;
      hasError = false;
      isAuthorized = false;
      users = [];
      trips = [];
      reservations = [];
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final adminDoc = await db
          .collection('admins')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));

      if (!adminDoc.exists) return;

      final results = await Future.wait([
        db.collection('users').get(const GetOptions(source: Source.server)),
        db.collection('trips').get(const GetOptions(source: Source.server)),
        db
            .collection('reservations')
            .get(const GetOptions(source: Source.server)),
      ]);

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      final weeklyActivity = List<int>.filled(7, 0);

      final now = DateTime.now();

      final today = DateTime(now.year, now.month, now.day);

      final monday = DateTime(
        today.year,
        today.month,
        today.day - (today.weekday - 1),
      );

      final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);

      for (final doc in results[1].docs) {
        final createdAt = doc.data()['createdAt'];

        if (createdAt is Timestamp) {
          final date = createdAt.toDate();

          if (!date.isBefore(monday) && date.isBefore(nextMonday)) {
            weeklyActivity[date.weekday - 1]++;
          }
        }
      }

      setState(() {
        isAuthorized = true;
        users = results[0].docs;
        trips = results[1].docs;
        reservations = results[2].docs;
        activity = weeklyActivity;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          hasError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Suppression sécurisée d'un trajet
  Future<void> deleteTrip(
    QueryDocumentSnapshot<Map<String, dynamic>> trip,
  ) async {
    if (isDeleting || !isAuthorized) return;

    final data = trip.data();

    if (data['reservedPlaces'] != 0) {
      showMessage(
        'Impossible de supprimer un trajet avec des réservations actives.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Supprimer le trajet ?'),
          content: Text(
            'Voulez-vous supprimer définitivement le trajet '
            '${data['departure']} → ${data['destination']} ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Supprimer', style: TextStyle(color: red)),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted || isDeleting) {
      return;
    }

    setState(() {
      isDeleting = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw StateError('Utilisateur non connecté');
      }

      final adminRef = db.collection('admins').doc(user.uid);
      final tripRef = db.collection('trips').doc(trip.id);

      await db.runTransaction<void>((transaction) async {
        final adminDoc = await transaction.get(adminRef);
        final tripDoc = await transaction.get(tripRef);

        if (!adminDoc.exists) {
          throw StateError('Accès administrateur non autorisé');
        }

        if (!tripDoc.exists) {
          throw StateError('Ce trajet n’existe plus');
        }

        final currentData = tripDoc.data()!;

        if (currentData['reservedPlaces'] != 0) {
          throw StateError('Ce trajet contient des réservations actives');
        }

        transaction.delete(tripRef);
      });

      if (!mounted) return;

      await loadDashboard();

      showMessage('Trajet supprimé avec succès.');
    } on FirebaseException catch (e) {
      showMessage(
        e.code == 'permission-denied'
            ? 'Suppression non autorisée.'
            : 'Impossible de supprimer le trajet.',
      );
    } on StateError catch (e) {
      showMessage(e.message.toString());
    } catch (e) {
      showMessage('Impossible de supprimer le trajet.');
    } finally {
      if (mounted) {
        setState(() {
          isDeleting = false;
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
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  Widget kpiCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        height: 128,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12, color: grey)),
          ],
        ),
      ),
    );
  }

  Widget activityChart() {
    final maxValue = activity.fold<int>(
      1,
      (max, value) => value > max ? value : max,
    );

    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trajets existants publiés cette semaine',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: grey,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(days.length, (index) {
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${activity[index]}',
                        style: const TextStyle(fontSize: 12, color: dark),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 24,
                        height: activity[index] == 0
                            ? 3.0
                            : activity[index] / maxValue * 80,
                        decoration: BoxDecoration(
                          color: activity[index] == 0 ? border : blue,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        days[index],
                        style: const TextStyle(fontSize: 11, color: grey),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> showManagement({
    required String title,
    required List<String> items,
    required IconData icon,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(title),
          content: SizedBox(
            width: 310,
            height: 320,
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'Aucune donnée à afficher.',
                      style: TextStyle(color: grey),
                    ),
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (context, index) {
                      return const Divider(color: border);
                    },
                    itemBuilder: (context, index) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon, color: blue),
                        title: Text(
                          items[index],
                          style: const TextStyle(fontSize: 13, color: dark),
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  // Fenêtre de gestion et modération des trajets
  Future<void> showTripsManagement() async {
    if (isDeleting || !isAuthorized) return;

    final selectedTrip =
        await showDialog<QueryDocumentSnapshot<Map<String, dynamic>>>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text('Gestion des trajets'),
              content: SizedBox(
                width: 310,
                height: 380,
                child: trips.isEmpty
                    ? const Center(
                        child: Text(
                          'Aucun trajet publié.',
                          style: TextStyle(color: grey),
                        ),
                      )
                    : ListView.separated(
                        itemCount: trips.length,
                        separatorBuilder: (context, index) {
                          return const Divider(color: border);
                        },
                        itemBuilder: (context, index) {
                          final trip = trips[index];
                          final data = trip.data();

                          final reserved = data['reservedPlaces'];
                          final canDelete = reserved == 0;

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.directions_car_outlined,
                                  color: blue,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${data['departure']} → '
                                        '${data['destination']}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: dark,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${data['driverName'] ?? 'Conducteur'}\n'
                                        '${data['date']} · ${data['time']}\n'
                                        '${data['price']} DT',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: grey,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        reserved == null
                                            ? 'Réservations non renseignées'
                                            : '$reserved place(s) réservée(s)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: canDelete ? green : red,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: canDelete
                                      ? 'Supprimer le trajet'
                                      : 'Suppression bloquée',
                                  icon: Icon(
                                    canDelete
                                        ? Icons.delete_outline
                                        : Icons.lock_outline,
                                    color: canDelete ? red : grey,
                                  ),
                                  onPressed: canDelete
                                      ? () {
                                          Navigator.pop(dialogContext, trip);
                                        }
                                      : null,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Fermer'),
                ),
              ],
            );
          },
        );

    if (selectedTrip != null && mounted) {
      await deleteTrip(selectedTrip);
    }
  }

  Widget managementRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required int count,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: blue, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: dark,
                ),
              ),
            ),
            Text(
              '$count',
              style: const TextStyle(color: blue, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: grey, size: 20),
          ],
        ),
      ),
    );
  }

  List<String> get userItems {
    return users.map((doc) {
      final data = doc.data();

      return '${data['name'] ?? 'Utilisateur'}\n'
          '${data['email'] ?? 'Email non renseigné'}';
    }).toList();
  }

  List<String> get reservationItems {
    return reservations.map((doc) {
      final data = doc.data();

      return '${data['route'] ?? 'Trajet'}\n'
          '${data['passengerName'] ?? 'Passager'}\n'
          '${data['places']} place(s) · ${data['total']} DT\n'
          '${data['status'] ?? 'Non renseigné'}';
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || isDeleting) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (hasError || !isAuthorized) {
      return Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasError ? Icons.error_outline : Icons.lock_outline,
                    size: 56,
                    color: grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    hasError
                        ? 'Impossible de charger le tableau de bord.'
                        : 'Accès administrateur non autorisé.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (hasError)
                    TextButton(
                      onPressed: loadDashboard,
                      child: const Text('Réessayer'),
                    ),
                  TextButton(
                    onPressed: logout,
                    child: const Text('Se déconnecter'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: RefreshIndicator(
              onRefresh: loadDashboard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'CoVoiturage',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: blue,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Actualiser',
                          onPressed: loadDashboard,
                          icon: const Icon(Icons.refresh, color: blue),
                        ),
                        IconButton(
                          tooltip: 'Déconnexion',
                          onPressed: logout,
                          icon: const Icon(Icons.logout, color: dark),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Tableau de bord',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Gérez et suivez votre plateforme.',
                      style: TextStyle(fontSize: 14, color: grey),
                    ),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: green,
                          size: 18,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Administrateur connecté',
                          style: TextStyle(color: green, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        kpiCard(
                          icon: Icons.people_outline,
                          value: '${users.length}',
                          label: 'Profils utilisateurs',
                          color: blue,
                        ),
                        const SizedBox(width: 12),
                        kpiCard(
                          icon: Icons.directions_car_outlined,
                          value: '${trips.length}',
                          label: 'Trajets publiés',
                          color: blue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        kpiCard(
                          icon: Icons.event_available_outlined,
                          value: '${reservations.length}',
                          label: 'Réservations',
                          color: green,
                        ),
                        const SizedBox(width: 12),
                        kpiCard(
                          icon: Icons.event_seat_outlined,
                          value: '$reservedPlacesCount',
                          label: 'Places réservées',
                          color: green,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Activité de la plateforme',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    activityChart(),
                    const SizedBox(height: 24),
                    const Text(
                      'Gestion et modération',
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
                          managementRow(
                            icon: Icons.people_outline,
                            label: 'Consulter les utilisateurs',
                            count: users.length,
                            onTap: () {
                              showManagement(
                                title: 'Utilisateurs',
                                items: userItems,
                                icon: Icons.person_outline,
                              );
                            },
                          ),
                          const Divider(color: border),
                          managementRow(
                            icon: Icons.directions_car_outlined,
                            label: 'Gérer les trajets',
                            count: trips.length,
                            onTap: showTripsManagement,
                          ),
                          const Divider(color: border),
                          managementRow(
                            icon: Icons.event_available_outlined,
                            label: 'Consulter les réservations',
                            count: reservations.length,
                            onTap: () {
                              showManagement(
                                title: 'Réservations',
                                items: reservationItems,
                                icon: Icons.event_available_outlined,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        'Données provenant de Firebase',
                        style: TextStyle(fontSize: 12, color: grey),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
