import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TripReview {
  final String id;
  final String reservationId;
  final String tripId;
  final String reviewerId;
  final String reviewedUserId;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  const TripReview({
    required this.id,
    required this.reservationId,
    required this.tripId,
    required this.reviewerId,
    required this.reviewedUserId,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory TripReview.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;

    return TripReview(
      id: doc.id,
      reservationId: data['reservationId'] as String,
      tripId: data['tripId'] as String,
      reviewerId: data['reviewerId'] as String,
      reviewedUserId: data['reviewedUserId'] as String,
      rating: (data['rating'] as num).toInt(),
      comment: data['comment'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class ReviewStore {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Vérifier si un avis a déjà été publié

  static Future<bool> hasReviewed(String reservationId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Utilisateur non connecté');
    }

    final doc = await _db
        .collection('reviews')
        .doc('${reservationId}_${user.uid}')
        .get();

    return doc.exists;
  }

  // Ajouter un avis

  static Future<void> addReview({
    required String reservationId,
    required int rating,
    required String comment,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Utilisateur non connecté');
    }

    if (rating < 1 || rating > 5) {
      throw StateError('La note doit être comprise entre 1 et 5');
    }

    final cleanComment = comment.trim();

    if (cleanComment.length > 500) {
      throw StateError('Le commentaire ne doit pas dépasser 500 caractères');
    }

    final reservationRef = _db.collection('reservations').doc(reservationId);

    final reviewRef = _db
        .collection('reviews')
        .doc('${reservationId}_${user.uid}');

    await _db.runTransaction<void>((transaction) async {
      final reservationDoc = await transaction.get(reservationRef);

      if (!reservationDoc.exists) {
        throw StateError('Réservation introuvable');
      }

      final data = reservationDoc.data()!;

      final passengerId = data['passengerId'] as String;
      final driverId = data['driverId'] as String;
      final tripId = data['tripId'] as String;

      // Vérifier la participation au trajet

      if (user.uid != passengerId && user.uid != driverId) {
        throw StateError('Vous ne pouvez pas noter ce trajet');
      }

      if (data['status'] != 'Confirmée') {
        throw StateError('Cette réservation ne permet pas de publier un avis');
      }

      final reviewedUserId = user.uid == passengerId ? driverId : passengerId;

      if (reviewedUserId == user.uid) {
        throw StateError('Vous ne pouvez pas vous noter vous-même');
      }

      final tripRef = _db.collection('trips').doc(tripId);

      final tripDoc = await transaction.get(tripRef);

      if (!tripDoc.exists) {
        throw StateError('Trajet introuvable');
      }

      if (tripDoc.data()!['status'] != 'completed') {
        throw StateError('Vous devez attendre la fin du trajet');
      }

      // Empêcher les avis en double

      final reviewDoc = await transaction.get(reviewRef);

      if (reviewDoc.exists) {
        throw StateError('Vous avez déjà donné votre avis');
      }

      transaction.set(reviewRef, {
        'reservationId': reservationId,
        'tripId': tripId,
        'reviewerId': user.uid,
        'reviewedUserId': reviewedUserId,
        'rating': rating,
        'comment': cleanComment,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Charger les avis reçus par un utilisateur

  static Future<List<TripReview>> loadReviews(String userId) async {
    if (FirebaseAuth.instance.currentUser == null) {
      return [];
    }

    final snapshot = await _db
        .collection('reviews')
        .where('reviewedUserId', isEqualTo: userId)
        .get();

    final reviews = snapshot.docs.map(TripReview.fromFirestore).toList();

    reviews.sort((a, b) {
      final dateA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

      final dateB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

      return dateB.compareTo(dateA);
    });

    return reviews;
  }

  // Charger mes avis reçus

  static Future<List<TripReview>> loadMyReviews() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return [];
    }

    return loadReviews(user.uid);
  }

  // Calculer la note moyenne

  static double averageRating(List<TripReview> reviews) {
    if (reviews.isEmpty) {
      return 0.0;
    }

    final total = reviews.fold<int>(0, (acc, review) => acc + review.rating);

    return total / reviews.length;
  }

  // Récupérer la note moyenne d'un utilisateur

  static Future<double> getAverageRating(String userId) async {
    final reviews = await loadReviews(userId);

    return averageRating(reviews);
  }
}
