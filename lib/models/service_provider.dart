// lib/models/service_provider.dart
class ServiceProvider {
  final String id;
  final String name;
  final String service;
  final String category;
  final String phone; // ajouté
  final double price;
  final double rating;
  final double latitude;
  final double longitude;
  final double distance;

  ServiceProvider({
    required this.id,
    required this.name,
    required this.service,
    required this.category,
    required this.phone, // ajouté
    required this.price,
    required this.rating,
    required this.latitude,
    required this.longitude,
    required this.distance,
  });

  // Nouvelle méthode : convertit en Map pour la navigation
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'service': service,
      'category': category,
      'phone': phone,  // <- Inclut le phone ici !
      'price': price,
      'rating': rating,
      'latitude': latitude,
      'longitude': longitude,
      'distance': distance,
    };
  }
}