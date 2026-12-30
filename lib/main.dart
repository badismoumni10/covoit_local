import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/trip_store.dart';
import 'screens/reservation_store.dart';

import 'data/repositories/firebase_trip_repository.dart';
import 'domain/usecases/get_trips.dart';
import 'presentation/bloc/trip_bloc.dart';
import 'presentation/bloc/trip_event.dart';
import 'presentation/bloc/trip_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(const CoVoiturageApp());
}

class CoVoiturageApp extends StatelessWidget {
  const CoVoiturageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CoVoiturage',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF206BD5)),
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),
        useMaterial3: true,
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasData) {
            final uid = snapshot.data!.uid;

            return BlocProvider<TripBloc>(
              key: ValueKey(uid),
              create: (context) {
                final repository = FirebaseTripRepository();

                return TripBloc(
                  repository: repository,
                  getTrips: GetTrips(repository),
                );
              },
              child: TripsLoader(key: ValueKey(uid)),
            );
          }

          TripStore.publications.clear();
          ReservationStore.reservations.clear();

          return const LoginScreen();
        },
      ),
    );
  }
}

class TripsLoader extends StatefulWidget {
  const TripsLoader({super.key});

  @override
  State<TripsLoader> createState() => _TripsLoaderState();
}

class _TripsLoaderState extends State<TripsLoader> {
  late Future<bool> loadingTrips;

  Future<bool> loadData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Utilisateur non connecté');
    }

    final adminDoc = await FirebaseFirestore.instance
        .collection('admins')
        .doc(user.uid)
        .get();

    if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw StateError('Session utilisateur modifiée');
    }

    if (adminDoc.exists) {
      TripStore.publications.clear();
      ReservationStore.reservations.clear();

      return true;
    }

    final bloc = context.read<TripBloc>();

    final result = bloc.stream.firstWhere(
      (state) => state is TripLoaded || state is TripError,
    );

    bloc.add(const LoadTrips());

    final state = await result;

    if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw StateError('Session utilisateur modifiée');
    }

    if (state is TripError) {
      throw StateError(state.message);
    }

    if (state is TripLoaded) {
      TripStore.publications
        ..clear()
        ..addAll(state.trips);
    }

    await ReservationStore.loadReservations();

    return false;
  }

  @override
  void initState() {
    super.initState();
    loadingTrips = loadData();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: loadingTrips,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Erreur de chargement des données'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        loadingTrips = loadData();
                      });
                    },
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.data == true) {
          return const AdminScreen();
        }

        return const HomeScreen();
      },
    );
  }
}
