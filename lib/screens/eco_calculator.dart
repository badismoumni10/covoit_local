import 'dart:math' as math;

class EcoCalculator {
  static const double roadFactor = 1.25;
  static const double co2PerKm = 0.150;

  static const Map<String, List<double>> cities = {
    'tunis': [36.8065, 10.1815],
    'nabeul': [36.4561, 10.7376],
    'hammamet': [36.4000, 10.6167],
    'sousse': [35.8256, 10.6369],
    'monastir': [35.7770, 10.8262],
    'sfax': [34.7406, 10.7603],
    'bizerte': [37.2744, 9.8739],
    'kelibia': [36.8476, 11.0939],
    'korba': [36.5786, 10.8586],
    'menzel temime': [36.7833, 10.9833],
    'soliman': [36.6964, 10.4917],
    'grombalia': [36.6111, 10.5000],
    'kairouan': [35.6781, 10.0963],
    'mahdia': [35.5047, 11.0622],
    'gabes': [33.8815, 10.0982],
    'medenine': [33.3549, 10.5055],
    'gafsa': [34.4250, 8.7842],
    'tozeur': [33.9197, 8.1335],
    'beja': [36.7256, 9.1817],
    'jendouba': [36.5011, 8.7802],
    'kasserine': [35.1676, 8.8365],
    'siliana': [36.0849, 9.3708],
    'zaghouan': [36.4029, 10.1429],
    'le kef': [36.1742, 8.7049],
    'sidi bouzid': [35.0382, 9.4849],
    'tataouine': [32.9297, 10.4518],
    'kebili': [33.7050, 8.9650],
    'ariana': [36.8625, 10.1956],
    'ben arous': [36.7531, 10.2189],
    'manouba': [36.8080, 10.0972],
    'djerba': [33.8750, 10.8575],
  };

  static String normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ô', 'o')
        .replaceAll('ï', 'i')
        .replaceAll('î', 'i')
        .replaceAll('û', 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  static double toRadians(double degrees) {
    return degrees * math.pi / 180;
  }

  static double? distanceKm(String departure, String destination) {
    final start = cities[normalize(departure)];
    final end = cities[normalize(destination)];

    if (start == null || end == null) {
      return null;
    }

    const earthRadius = 6371.0;

    final lat1 = toRadians(start[0]);
    final lat2 = toRadians(end[0]);

    final deltaLat = toRadians(end[0] - start[0]);
    final deltaLon = toRadians(end[1] - start[1]);

    final a =
        math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(deltaLon / 2), 2);

    final safeA = a.clamp(0.0, 1.0).toDouble();

    final c = 2 * math.atan2(math.sqrt(safeA), math.sqrt(1 - safeA));

    final directDistance = earthRadius * c;

    return directDistance * roadFactor;
  }

  static double? estimatedCo2Saved({
    required String departure,
    required String destination,
    required int passengers,
  }) {
    final distance = distanceKm(departure, destination);

    if (distance == null) {
      return null;
    }

    if (passengers <= 0) {
      return 0.0;
    }

    return distance * co2PerKm * passengers;
  }
}
