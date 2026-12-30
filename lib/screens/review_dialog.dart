import 'package:flutter/material.dart';
import 'review_store.dart';

class ReviewDialog extends StatefulWidget {
  final String reservationId;
  final String reviewedName;

  const ReviewDialog({
    super.key,
    required this.reservationId,
    required this.reviewedName,
  });

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const gold = Color(0xFFF59E0B);
  static const red = Color(0xFFDC2626);

  final TextEditingController commentController = TextEditingController();

  int rating = 0;
  bool isSubmitting = false;
  bool isChecking = true;
  bool alreadyReviewed = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    checkReview();
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  Future<void> checkReview() async {
    try {
      final exists = await ReviewStore.hasReviewed(widget.reservationId);

      if (!mounted) return;

      setState(() {
        alreadyReviewed = exists;
        isChecking = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isChecking = false;
        errorMessage = 'Impossible de vérifier votre avis.';
      });
    }
  }

  String get ratingLabel {
    switch (rating) {
      case 1:
        return 'Très insatisfait';
      case 2:
        return 'Insatisfait';
      case 3:
        return 'Satisfait';
      case 4:
        return 'Très satisfait';
      case 5:
        return 'Excellent';
      default:
        return 'Sélectionnez une note';
    }
  }

  Future<void> submitReview() async {
    if (isSubmitting || isChecking || alreadyReviewed) {
      return;
    }

    if (rating < 1 || rating > 5) {
      setState(() {
        errorMessage = 'Veuillez sélectionner une note.';
      });
      return;
    }

    setState(() {
      isSubmitting = true;
      errorMessage = null;
    });

    try {
      await ReviewStore.addReview(
        reservationId: widget.reservationId,
        rating: rating,
        comment: commentController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSubmitting = false;

        errorMessage = e is StateError
            ? e.message.toString()
            : 'Impossible de publier votre avis. Réessayez.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isSubmitting,
      child: AlertDialog(
        backgroundColor: Colors.white,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: const Text(
          'Donner un avis',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: dark,
          ),
        ),

        content: SizedBox(
          width: 310,
          child: SingleChildScrollView(
            child: isChecking
                ? const Center(child: CircularProgressIndicator())
                : alreadyReviewed
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 56,
                        color: Color(0xFF16A34A),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Vous avez déjà donné votre avis pour ce trajet.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircleAvatar(
                        radius: 30,
                        backgroundColor: Color(0xFFEAF2FF),
                        child: Icon(
                          Icons.person_outline,
                          color: blue,
                          size: 34,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        widget.reviewedName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Comment s’est passé votre trajet ?',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: grey, fontSize: 14),
                      ),

                      const SizedBox(height: 20),

                      // Étoiles interactives
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final value = index + 1;

                          return Expanded(
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: '$value étoile(s)',
                              onPressed: isSubmitting
                                  ? null
                                  : () {
                                      setState(() {
                                        rating = value;
                                        errorMessage = null;
                                      });
                                    },
                              icon: Icon(
                                value <= rating
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: gold,
                                size: 34,
                              ),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        ratingLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: blue,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Commentaire
                      TextField(
                        controller: commentController,
                        enabled: !isSubmitting,
                        maxLines: 4,
                        maxLength: 500,
                        decoration: InputDecoration(
                          labelText: 'Commentaire',
                          hintText: 'Partagez votre expérience...',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const Text(
                        'Votre commentaire est facultatif.',
                        style: TextStyle(color: grey, fontSize: 12),
                      ),

                      if (errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: red, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: isSubmitting
                ? null
                : () => Navigator.pop(context, false),
            child: Text(alreadyReviewed ? 'Fermer' : 'Annuler'),
          ),

          if (!alreadyReviewed && !isChecking)
            ElevatedButton(
              onPressed: isSubmitting ? null : submitReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Publier mon avis'),
            ),
        ],
      ),
    );
  }
}
