import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  String formatDate(dynamic value) {
    if (value is! Timestamp) return '';

    final date = value.toDate();

    return '${date.day}/${date.month}/${date.year} '
        '· ${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Widget notificationCard({
    required IconData icon,
    required String title,
    required String message,
    required String date,
    Color color = blue,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: const TextStyle(fontSize: 13, color: grey),
                ),
                if (date.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(date, style: const TextStyle(fontSize: 11, color: grey)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget messageNotification(
    QueryDocumentSnapshot<Map<String, dynamic>> reservation,
    String uid,
  ) {
    final data = reservation.data();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: reservation.reference
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Impossible de charger les messages.',
            style: TextStyle(color: grey),
          );
        }

        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final received = snapshot.data!.docs
            .where((doc) => doc.data()['senderId'] != uid)
            .toList();

        if (received.isEmpty) {
          return const SizedBox.shrink();
        }

        final message = received.first.data();

        final sender = data['driverId'] == uid
            ? data['passengerName'] ?? 'Passager'
            : data['driver'] ?? 'Conducteur';

        return notificationCard(
          icon: Icons.chat_bubble_outline,
          title: 'Message reçu',
          message: '$sender : ${message['text'] ?? ''}',
          date: formatDate(message['createdAt']),
        );
      },
    );
  }

  Widget reservationNotifications(String uid, bool isDriver) {
    final field = isDriver ? 'driverId' : 'passengerId';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('reservations')
          .where(field, isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Impossible de charger les notifications.',
            style: TextStyle(color: grey),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs.toList();

        docs.sort((a, b) {
          final first = a.data()['createdAt'];
          final second = b.data()['createdAt'];

          final firstTime = first is Timestamp
              ? first.millisecondsSinceEpoch
              : 0;

          final secondTime = second is Timestamp
              ? second.millisecondsSinceEpoch
              : 0;

          return secondTime.compareTo(firstTime);
        });

        if (docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: Text('Aucune notification.', style: TextStyle(color: grey)),
          );
        }

        return Column(
          children: [
            for (final doc in docs) ...[
              notificationCard(
                icon: isDriver
                    ? Icons.event_available_outlined
                    : Icons.check_circle_outline,
                title: isDriver ? 'Réservation reçue' : 'Réservation confirmée',
                message: isDriver
                    ? '${doc.data()['passengerName'] ?? 'Un passager'} '
                          'a réservé ${doc.data()['places']} place(s) '
                          'pour ${doc.data()['route']}.'
                    : 'Votre réservation pour '
                          '${doc.data()['route']} est confirmée.',
                date: formatDate(doc.data()['createdAt']),
                color: const Color(0xFF16A34A),
              ),
              messageNotification(doc, uid),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: user == null
          ? const Center(child: Text('Utilisateur non connecté.'))
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 390),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'Votre activité',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Retrouvez vos réservations et messages reçus.',
                        style: TextStyle(color: grey),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Activité conducteur',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      reservationNotifications(user.uid, true),
                      const SizedBox(height: 20),
                      const Text(
                        'Activité passager',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      reservationNotifications(user.uid, false),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
