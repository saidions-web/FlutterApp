import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' show sin, cos, sqrt, asin, pi;
import 'reservation_screen.dart';
import '../../services/auth_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isLoading = true;
  String userLocation = "Localisation en cours...";
  String? selectedCategory;
  int _selectedIndex = 0;

  List<Map<String, dynamic>> allProviders = [];
  List<Map<String, dynamic>> nearbyProviders = [];
  List<Map<String, dynamic>> filteredProviders = [];

  Map<String, dynamic>? userData;
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadNearbyProviders();
  }

  // ========================== USER DATA ==========================
  Future<void> _loadUserData() async {
    final data = await AuthService().getUserData();
    setState(() => userData = data);
  }

  // ========================== LOCALISATION ==========================
  Future<Position?> _getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _showPopup("Localisation désactivée", "Veuillez activer la localisation.");
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showPopup("Permission refusée", "Autorisez la localisation pour continuer.");
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showPopup("Permission bloquée", "Activez la localisation dans les paramètres.");
      return null;
    }

    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  // ========================== POPUP ==========================
  void _showPopup(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK")),
        ],
      ),
    );
  }

  // ========================== DISTANCE ==========================
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) * cos(lat2 * pi / 180) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * asin(sqrt(a));
    return R * c;
  }

  // ========================== LOAD PROVIDERS ==========================
  Future<void> _loadNearbyProviders() async {
    setState(() => isLoading = true);

    final position = await _getCurrentLocation();
    if (position == null) {
      setState(() {
        isLoading = false;
        userLocation = "Localisation indisponible";
      });
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance.collection('providers').get();
      List<Map<String, dynamic>> providers = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['latitude'] == null || data['longitude'] == null) continue;

        final distance = _calculateDistance(
          position.latitude,
          position.longitude,
          (data['latitude'] as num).toDouble(),
          (data['longitude'] as num).toDouble(),
        );

        if (distance <= 10) {
          providers.add({
            'id': doc.id,
            'name': data['name'] ?? 'Inconnu',
            'service': data['service'] ?? 'Service',
            'category': data['category'] ?? 'Autre',
            'price': (data['price'] ?? 0).toString(),
            'rating': (data['rating'] ?? 0).toDouble(),
            'distance': distance.toStringAsFixed(1),
          });
        }
      }

      providers.sort((a, b) => double.parse(a['distance']).compareTo(double.parse(b['distance'])));

      setState(() {
        allProviders = providers;
        nearbyProviders = providers;
        filteredProviders = providers;
        userLocation = "À proximité (${providers.length})";
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void _filterByCategory(String? category) {
    setState(() {
      selectedCategory = category;
      _applyFilters();
    });
  }

  // ====================== FILTRAGE CORRIGÉ ======================
  void _applyFilters() {
    final query = searchQuery.trim().toLowerCase();
    final selectedCat = selectedCategory?.trim().toLowerCase();

    filteredProviders = allProviders.where((p) {
      final providerName = (p['name'] ?? '').toString().trim().toLowerCase();
      final providerCategory = (p['category'] ?? '').toString().trim().toLowerCase();

      final matchCategory = selectedCat == null || providerCategory == selectedCat;
      final matchSearch = providerName.contains(query);

      return matchCategory && matchSearch;
    }).toList();
  }

  void _onSearchChanged(String value) {
    setState(() {
      searchQuery = value;
      _applyFilters();
    });
  }

  void _goToReservation(Map<String, dynamic> provider) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReservationScreen(provider: provider)),
    );
  }

  void _onNavTap(int index) {
    setState(() => _selectedIndex = index);
    if (index == 1) {
      Navigator.pushNamed(context, '/historique');
    } else if (index == 2) {
      Navigator.pushNamed(context, '/profile');
    }
  }

  // ========================== UI ==========================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : RefreshIndicator(
        onRefresh: _loadNearbyProviders,
        color: Colors.orange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== HEADER =====
              Row(
                children: [
                  const Icon(Icons.person, size: 32, color: Colors.orange),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Bienvenue,", style: TextStyle(fontSize: 15, color: Colors.black54)),
                        Text(userData?['name'] ?? "Utilisateur",
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      await AuthService().signOut();
                      if (context.mounted) Navigator.pushReplacementNamed(context, '/login');
                    },
                    child: const Icon(Icons.logout, color: Colors.black54, size: 28),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ===== Bannière =====
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      image: const DecorationImage(
                        image: AssetImage('assets/banner.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: -25,
                    child: Material(
                      elevation: 5,
                      borderRadius: BorderRadius.circular(30),
                      child: TextField(
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: "Rechercher un prestataire...",
                          prefixIcon: const Icon(Icons.search, color: Colors.grey),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),

              // ===== CATEGORIES =====
              _buildSectionTitle("Catégories"),
              const SizedBox(height: 15),
              _buildCategoryRow(),
              const SizedBox(height: 25),

              // ===== PRESTATAIRES =====
              _buildSectionTitle("Prestataires (${filteredProviders.length})"),
              const SizedBox(height: 15),
              filteredProviders.isEmpty
                  ? const Center(
                child: Column(
                  children: [
                    Icon(Icons.search_off, size: 60, color: Colors.grey),
                    SizedBox(height: 8),
                    Text("Aucun prestataire trouvé."),
                  ],
                ),
              )
                  : _buildProvidersList(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.orange,
        unselectedItemColor: Colors.grey,
        onTap: _onNavTap,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Accueil"),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: "Historique"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profil"),
        ],
      ),
    );
  }

  // ======================= UI HELPERS =======================
  Widget _buildSectionTitle(String text) =>
      Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold));

  Widget _buildCategoryRow() {
    final cats = [
      {'label': 'Tous', 'icon': Icons.apps, 'color': Colors.grey},
      {'label': 'Nettoyage', 'icon': Icons.cleaning_services, 'color': Colors.teal},
      {'label': 'Peinture', 'icon': Icons.brush, 'color': Colors.deepPurple},
      {'label': 'Babysitting', 'icon': Icons.child_care, 'color': Colors.orange},
      {'label': 'Electricité', 'icon': Icons.electrical_services, 'color': Colors.yellow},
      {'label': 'Plomberie', 'icon': Icons.plumbing, 'color': Colors.blue},
      {'label': 'Menuiserie', 'icon': Icons.handyman, 'color': Colors.brown},
      {'label': 'Jardinage', 'icon': Icons.park, 'color': Colors.green},
      {'label': 'Clim', 'icon': Icons.ac_unit, 'color': Colors.lightBlue},
      {'label': 'Beauté', 'icon': Icons.face, 'color': Colors.pink},
      {'label': 'Pet Sitting', 'icon': Icons.pets, 'color': Colors.deepOrange},
      {'label': 'Serrurerie', 'icon': Icons.lock, 'color': Colors.redAccent},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: cats.map((c) {
          final isSelected = selectedCategory == c['label'] || (c['label'] == 'Tous' && selectedCategory == null);

          return GestureDetector(
            onTap: () => _filterByCategory(c['label'] == 'Tous' ? null : c['label'] as String),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? c['color'] as Color : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c['color'] as Color),
              ),
              child: Row(
                children: [
                  Icon(c['icon'] as IconData, color: isSelected ? Colors.white : c['color'] as Color),
                  const SizedBox(width: 6),
                  Text(
                    c['label'] as String,
                    style: TextStyle(color: isSelected ? Colors.white : c['color'] as Color),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProvidersList() {
    return Column(
      children: filteredProviders.map((p) {
        return GestureDetector(
          onTap: () => _goToReservation(p),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
            ),
            child: Row(
              children: [
                const Icon(Icons.person_pin_circle, size: 48, color: Colors.orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        '${p['service']} • ${p['category']} • ${p['distance']} km',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          Text(' ${p['rating']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ),
                ),
                Text(
                  "${p['price']} DNT",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
