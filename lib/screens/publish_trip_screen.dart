import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'my_trips_screen.dart';
import 'trip_store.dart';
import 'map_screen.dart';
import 'conversations_screen.dart';
import 'profile_screen.dart';

import '../data/repositories/firebase_trip_repository.dart';
import '../domain/usecases/get_trips.dart';
import '../presentation/bloc/trip_bloc.dart';
import '../presentation/bloc/trip_event.dart';
import '../presentation/bloc/trip_state.dart';

class PublishTripScreen extends StatelessWidget {
  const PublishTripScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TripBloc>(
      create: (context) {
        final repository = FirebaseTripRepository();

        return TripBloc(repository: repository, getTrips: GetTrips(repository));
      },
      child: const _PublishTripView(),
    );
  }
}

class _PublishTripView extends StatefulWidget {
  const _PublishTripView();

  @override
  State<_PublishTripView> createState() => _PublishTripViewState();
}

class _PublishTripViewState extends State<_PublishTripView> {
  static const blue = Color(0xFF206BD5);
  static const dark = Color(0xFF0F172A);
  static const grey = Color(0xFF64748B);
  static const green = Color(0xFF16A34A);
  static const background = Color(0xFFF7F9FC);
  static const border = Color(0xFFE2E8F0);

  final formKey = GlobalKey<FormState>();

  final departureController = TextEditingController();
  final destinationController = TextEditingController();
  final dateController = TextEditingController();
  final timeController = TextEditingController();
  final placesController = TextEditingController();
  final priceController = TextEditingController();

  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  bool isPublishing = false;

  @override
  void dispose() {
    departureController.dispose();
    destinationController.dispose();
    dateController.dispose();
    timeController.dispose();
    placesController.dispose();
    priceController.dispose();
    super.dispose();
  }

  void comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité bientôt disponible')),
    );
  }

  void openProfile() {
    if (isPublishing) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  void navigateTo(int index) {
    if (isPublishing) return;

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

  Future<void> selectDate() async {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
        dateController.text = '${date.day}/${date.month}/${date.year}';
      });
    }
  }

  Future<void> selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? const TimeOfDay(hour: 8, minute: 0),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (time != null && mounted) {
      setState(() {
        selectedTime = time;

        final hour = time.hour.toString().padLeft(2, '0');

        final minute = time.minute.toString().padLeft(2, '0');

        timeController.text = '$hour:$minute';
      });
    }
  }

  Widget tripField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType? keyboardType,
    String? suffix,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: dark,
          ),
        ),

        const SizedBox(height: 6),

        TextFormField(
          controller: controller,
          enabled: !isPublishing,
          readOnly: readOnly,
          onTap: onTap,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 14, color: dark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: grey, fontSize: 14),
            prefixIcon: Icon(icon, color: grey, size: 20),
            suffixText: suffix,
            filled: true,
            fillColor: background,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: border),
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
          validator:
              validator ??
              (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ce champ est obligatoire';
                }

                return null;
              },
        ),

        const SizedBox(height: 14),
      ],
    );
  }

  void publishTrip() {
    if (isPublishing) return;

    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (departureController.text.trim().toLowerCase() ==
        destinationController.text.trim().toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le départ et la destination doivent être différents.'),
        ),
      );

      return;
    }

    if (selectedDate == null || selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez choisir une date et une heure.'),
        ),
      );

      return;
    }

    final departureDateTime = DateTime(
      selectedDate!.year,
      selectedDate!.month,
      selectedDate!.day,
      selectedTime!.hour,
      selectedTime!.minute,
    );

    if (!departureDateTime.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choisissez une date et une heure futures.'),
        ),
      );

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isPublishing = true;
    });

    final trip = PublishedTrip(
      departure: departureController.text.trim(),
      destination: destinationController.text.trim(),
      date: dateController.text,
      time: timeController.text,
      places: int.parse(placesController.text.trim()),
      price: double.parse(priceController.text.trim().replaceAll(',', '.')),
    );

    context.read<TripBloc>().add(AddTrip(trip));
  }

  Future<void> handleTripState(TripState state) async {
    if (!mounted || !isPublishing) return;

    if (state is TripOperationSuccess) {
      TripStore.publications
        ..clear()
        ..addAll(state.trips);

      await showSuccessDialog();

      return;
    }

    if (state is TripError) {
      if (state.message.contains('mais actualisation impossible')) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.message)));

        await showSuccessDialog(refreshFailed: true);

        return;
      }

      setState(() {
        isPublishing = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.message)));
    }
  }

  Future<void> showSuccessDialog({bool refreshFailed = false}) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.all(24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 342),
              padding: const EdgeInsets.all(20),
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
                      size: 36,
                      color: green,
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Trajet publié !',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    refreshFailed
                        ? 'Votre trajet a été enregistré. '
                              'Veuillez actualiser vos publications.'
                        : 'Votre trajet a été publié avec succès.',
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
                          '${departureController.text.trim()} → '
                          '${destinationController.text.trim()}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          '${dateController.text} · '
                          '${timeController.text}',
                          style: const TextStyle(fontSize: 13, color: grey),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          '${placesController.text} place(s) · '
                          '${priceController.text} DT / place',
                          style: const TextStyle(fontSize: 13, color: grey),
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
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Terminer',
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

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const MyTripsScreen(initialShowReservations: false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TripBloc, TripState>(
      listener: (context, state) {
        handleTripState(state);
      },
      child: PopScope(
        canPop: !isPublishing,
        child: Scaffold(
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
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: isPublishing
                                  ? null
                                  : () {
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
                            onPressed: isPublishing ? null : comingSoon,
                            icon: const Icon(
                              Icons.notifications_none,
                              color: dark,
                            ),
                          ),

                          IconButton(
                            onPressed: isPublishing ? null : openProfile,
                            icon: const Icon(
                              Icons.account_circle_outlined,
                              color: dark,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Publier un trajet',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: dark,
                        ),
                      ),

                      const SizedBox(height: 6),

                      const Text(
                        'Partagez votre trajet avec des passagers.',
                        style: TextStyle(fontSize: 14, color: grey),
                      ),

                      const SizedBox(height: 20),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border),
                        ),
                        child: Form(
                          key: formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              tripField(
                                label: 'Ville de départ',
                                hint: 'Tunis',
                                icon: Icons.location_on_outlined,
                                controller: departureController,
                              ),

                              tripField(
                                label: 'Ville de destination',
                                hint: 'Nabeul',
                                icon: Icons.location_on_outlined,
                                controller: destinationController,
                              ),

                              tripField(
                                label: 'Date du trajet',
                                hint: 'Choisir une date',
                                icon: Icons.calendar_today_outlined,
                                controller: dateController,
                                readOnly: true,
                                onTap: selectDate,
                              ),

                              tripField(
                                label: 'Heure de départ',
                                hint: '08:00',
                                icon: Icons.access_time,
                                controller: timeController,
                                readOnly: true,
                                onTap: selectTime,
                              ),

                              tripField(
                                label: 'Nombre de places',
                                hint: '3',
                                icon: Icons.people_outline,
                                controller: placesController,
                                keyboardType: TextInputType.number,
                                suffix: 'places',
                                validator: (value) {
                                  final places = int.tryParse(
                                    value?.trim() ?? '',
                                  );

                                  if (places == null ||
                                      places < 1 ||
                                      places > 8) {
                                    return 'Choisissez entre 1 et 8 places';
                                  }

                                  return null;
                                },
                              ),

                              tripField(
                                label: 'Prix par personne',
                                hint: '8',
                                icon: Icons.account_balance_wallet_outlined,
                                controller: priceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                suffix: 'DT',
                                validator: (value) {
                                  final price = double.tryParse(
                                    (value ?? '').trim().replaceAll(',', '.'),
                                  );

                                  if (price == null ||
                                      !price.isFinite ||
                                      price <= 0) {
                                    return 'Saisissez un prix valide';
                                  }

                                  return null;
                                },
                              ),

                              const SizedBox(height: 4),

                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: isPublishing ? null : publishTrip,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: blue,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: isPublishing
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: blue,
                                          ),
                                        )
                                      : const Text(
                                          'Publier le trajet',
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
                    ],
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
              currentIndex: 0,
              selectedItemColor: grey,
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
        ),
      ),
    );
  }
}
