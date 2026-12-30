import 'package:flutter/material.dart';

class TripFilters {
  final double maxPrice;
  final bool nonSmoker;
  final bool animals;
  final bool luggage;

  const TripFilters({
    this.maxPrice = 20,
    this.nonSmoker = false,
    this.animals = false,
    this.luggage = false,
  });
}

class FiltersDialog extends StatefulWidget {
  final TripFilters initialFilters;

  const FiltersDialog({super.key, this.initialFilters = const TripFilters()});

  @override
  State<FiltersDialog> createState() => _FiltersDialogState();
}

class _FiltersDialogState extends State<FiltersDialog> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);

  late double maxPrice;
  late bool nonSmoker;
  late bool animals;
  late bool luggage;

  @override
  void initState() {
    super.initState();

    maxPrice = widget.initialFilters.maxPrice;
    nonSmoker = widget.initialFilters.nonSmoker;
    animals = widget.initialFilters.animals;
    luggage = widget.initialFilters.luggage;
  }

  // Réinitialiser les filtres
  void resetFilters() {
    setState(() {
      maxPrice = 20;
      nonSmoker = false;
      animals = false;
      luggage = false;
    });
  }

  // Appliquer les filtres
  void applyFilters() {
    Navigator.pop(
      context,
      TripFilters(
        maxPrice: maxPrice,
        nonSmoker: nonSmoker,
        animals: animals,
        luggage: luggage,
      ),
    );
  }

  // Option de préférence
  Widget preferenceOption({
    required String label,
    required IconData icon,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      activeColor: blue,
      controlAffinity: ListTileControlAffinity.trailing,
      secondary: Icon(icon, color: grey, size: 22),
      title: Text(label, style: const TextStyle(fontSize: 14, color: dark)),
      value: value,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: Container(
        constraints: const BoxConstraints(maxWidth: 342),
        padding: const EdgeInsets.all(20),

        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // En-tête
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filtres',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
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

              const Divider(color: border),

              const SizedBox(height: 16),

              // Prix maximum
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Prix maximum',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: dark,
                    ),
                  ),

                  Text(
                    '${maxPrice.toInt()} DT',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: blue,
                    ),
                  ),
                ],
              ),

              Slider(
                value: maxPrice,
                min: 5,
                max: 50,
                divisions: 45,
                activeColor: blue,
                inactiveColor: border,
                label: '${maxPrice.toInt()} DT',

                onChanged: (value) {
                  setState(() {
                    maxPrice = value;
                  });
                },
              ),

              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('5 DT', style: TextStyle(fontSize: 12, color: grey)),

                  Text('50 DT', style: TextStyle(fontSize: 12, color: grey)),
                ],
              ),

              const SizedBox(height: 16),

              const Divider(color: border),

              const SizedBox(height: 16),

              // Préférences
              const Text(
                'Préférences',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: dark,
                ),
              ),

              const SizedBox(height: 8),

              preferenceOption(
                label: 'Non-fumeur',
                icon: Icons.smoke_free,
                value: nonSmoker,
                onChanged: (value) {
                  setState(() {
                    nonSmoker = value ?? false;
                  });
                },
              ),

              preferenceOption(
                label: 'Animaux acceptés',
                icon: Icons.pets_outlined,
                value: animals,
                onChanged: (value) {
                  setState(() {
                    animals = value ?? false;
                  });
                },
              ),

              preferenceOption(
                label: 'Bagages acceptés',
                icon: Icons.luggage_outlined,
                value: luggage,
                onChanged: (value) {
                  setState(() {
                    luggage = value ?? false;
                  });
                },
              ),

              const SizedBox(height: 20),

              // Bouton Appliquer
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: applyFilters,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),

                  child: const Text(
                    'Appliquer les filtres',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Bouton Réinitialiser
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: resetFilters,

                  style: OutlinedButton.styleFrom(
                    foregroundColor: blue,
                    side: const BorderSide(color: blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),

                  child: const Text(
                    'Réinitialiser',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
