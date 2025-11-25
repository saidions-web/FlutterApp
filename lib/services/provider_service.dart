import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/service_provider.dart';
import 'location_service.dart';

class ProviderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocationService _locationService = LocationService();

  Future<List<ServiceProvider>> getNearbyProviders({double maxDistance = 10.0}) async {
    final position = await _locationService.getCurrentLocation();
    if (position == null) return [];

    final QuerySnapshot snapshot = await _firestore.collection('providers').get();

    List<ServiceProvider> providers = [];

    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final double lat = data['latitude'];
      final double lng = data['longitude'];

      final distance = _locationService.calculateDistance(
        position.latitude,
        position.longitude,
        lat,
        lng,
      );

      if (distance <= maxDistance) {
        providers.add(ServiceProvider(
          id: doc.id,
          name: data['name'],
          service: data['service'],
          category: data['category'] ?? '', // Corrigé : lu depuis Firestore
          phone: data['phone'] ?? '', // Corrigé : lu depuis Firestore
          price: data['price'].toDouble(),
          rating: data['rating'].toDouble(),
          latitude: lat,
          longitude: lng,
          distance: double.parse(distance.toStringAsFixed(1)),
        ));
      }
    }

    providers.sort((a, b) => a.distance.compareTo(b.distance));
    return providers;
  }
}