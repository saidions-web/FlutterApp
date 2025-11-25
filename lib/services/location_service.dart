// lib/services/location_service.dart

import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  /// Retourne la Position ou null si échec
  Future<Position?> getCurrentLocation() async {
    // Vérifier si les services de localisation sont activés
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      print("🔴 Localisation désactivée");
      return null;
    }

    // Vérifier permission
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.denied) {
        print("🔴 Permission refusée");
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      print("🔴 Permission définitivement refusée");
      return null;
    }

    // Obtenir position
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print("Erreur localisation : $e");
      return null;
    }
  }

  /// Convertit latitude/longitude → Ville + Pays
  Future<String?> getAddressFromPosition(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) return null;

      final place = placemarks.first;

      return "${place.locality}, ${place.country}";
    } catch (e) {
      print("Erreur reverse geocoding : $e");
      return null;
    }
  }

  /// Calcul distance en km
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000;
  }
}
