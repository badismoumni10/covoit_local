import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MessagesScreen extends StatefulWidget {
  final String driverName;
  final String trip;
  final String? reservationId;

  const MessagesScreen({
    super.key,
    this.driverName = 'Badis M.',
    this.trip = 'Tunis → Nabeul',
    this.reservationId,
  });

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  final messageController = TextEditingController();
  final scrollController = ScrollController();

  bool isSending = false;

  CollectionReference<Map<String, dynamic>>? get messagesRef {
    final id = widget.reservationId;

    if (id == null || id.isEmpty) return null;

    return FirebaseFirestore.instance
        .collection('reservations')
        .doc(id)
        .collection('messages');
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> sendMessage() async {
    final message = messageController.text.trim();
    final user = FirebaseAuth.instance.currentUser;
    final ref = messagesRef;

    if (message.isEmpty || isSending) return;

    if (user == null || ref == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune conversation sélectionnée.')),
      );
      return;
    }

    setState(() {
      isSending = true;
    });

    try {
      await ref.add({
        'text': message,
        'senderId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      if (messageController.text.trim() == message) {
        messageController.clear();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’envoyer le message.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  Widget messageBubble(Map<String, dynamic> message) {
    final bool sent = message['sent'];

    return Align(
      alignment: sent ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        constraints: const BoxConstraints(maxWidth: 244),
        child: Column(
          crossAxisAlignment: sent
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: sent ? blue : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                message['text'],
                style: TextStyle(
                  fontSize: 14,
                  color: sent ? Colors.white : dark,
                ),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              message['time'],
              style: const TextStyle(fontSize: 10, color: grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 342,
        constraints: const BoxConstraints(maxHeight: 480),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDBEAFE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_outline,
                    color: blue,
                    size: 26,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.driverName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        widget.trip,
                        style: const TextStyle(fontSize: 12, color: grey),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.close, color: grey),
                ),
              ],
            ),

            const SizedBox(height: 12),

            const Divider(color: border),

            const SizedBox(height: 8),

            const Text(
              "Conversation",
              style: TextStyle(fontSize: 12, color: grey),
            ),

            const SizedBox(height: 16),

            Expanded(
              child: messagesRef == null
                  ? const Center(
                      child: Text('Aucune conversation sélectionnée.'),
                    )
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: messagesRef!
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text('Erreur de chargement des messages.'),
                          );
                        }

                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final docs = snapshot.data!.docs;

                        if (docs.isEmpty) {
                          return const Center(child: Text('Aucun message.'));
                        }

                        return ListView.builder(
                          controller: scrollController,
                          reverse: true,
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final data = docs[index].data();

                            final timestamp = data['createdAt'] as Timestamp?;

                            final time = timestamp == null
                                ? 'Envoi...'
                                : TimeOfDay.fromDateTime(
                                    timestamp.toDate(),
                                  ).format(context);

                            return messageBubble({
                              'text': data['text'],
                              'sent':
                                  data['senderId'] ==
                                  FirebaseAuth.instance.currentUser?.uid,
                              'time': time,
                            });
                          },
                        );
                      },
                    ),
            ),

            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    maxLength: 2000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => sendMessage(),
                    style: const TextStyle(fontSize: 14, color: dark),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Votre message...',
                      hintStyle: const TextStyle(fontSize: 14, color: grey),
                      filled: true,
                      fillColor: background,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: blue),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                SizedBox(
                  width: 44,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: isSending || messagesRef == null
                        ? null
                        : sendMessage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Icon(Icons.send_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
