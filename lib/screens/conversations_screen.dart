import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'messages_screen.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const background = Color(0xFFF7F9FC);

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
          'Messages',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: user == null
          ? const Center(child: Text('Utilisateur non connecté.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('reservations')
                  .where(
                    Filter.or(
                      Filter('passengerId', isEqualTo: user.uid),
                      Filter('driverId', isEqualTo: user.uid),
                    ),
                  )
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Impossible de charger les conversations.'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucune conversation disponible.',
                      style: TextStyle(color: grey),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();

                    final isDriver = data['driverId'] == user.uid;

                    final name = isDriver
                        ? (data['passengerName'] as String? ?? 'Passager')
                        : (data['driver'] as String? ?? 'Conducteur');

                    final route = data['route'] as String? ?? '';

                    final date = data['date'] as String? ?? '';

                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFDBEAFE),
                          child: Icon(Icons.person_outline, color: blue),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(
                            color: dark,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '$route\n$date',
                          style: const TextStyle(color: grey),
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right, color: blue),
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (context) => MessagesScreen(
                              driverName: name,
                              trip: route,
                              reservationId: doc.id,
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
