import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService(); // Service pour gérer l'authentification

  bool isLoading = true; // Pour savoir si les données sont en cours de chargement
  bool isEditing = false; // Pour savoir si l'utilisateur modifie ses infos

  // Contrôleurs pour les champs de texte
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final locationController = TextEditingController();
  final metierController = TextEditingController();

  static const Color orange = Color(0xFFFFA726); // Couleur principale
  static const Color background = Color(0xFFF9F9F9); // Couleur de fond

  @override
  void initState() {
    super.initState();
    _loadUser(); // Charger les données de l'utilisateur au démarrage
  }

  // === Charger les infos de l'utilisateur depuis AuthService ===
  Future<void> _loadUser() async {
    setState(() => isLoading = true); // Affiche le chargement
    final data = await _authService.getUserData();

    if (data != null) {
      nameController.text = data['name'] ?? '';
      phoneController.text = data['phone'] ?? '';
      locationController.text = data['location'] ?? '';
      metierController.text = data['metier'] ?? '';
    }

    setState(() => isLoading = false); // Arrête le chargement
  }

  // === Sauvegarder les modifications ===
  Future<void> _saveChanges() async {
    await _authService.updateUserData(
      name: nameController.text,
      phone: phoneController.text,
      location: locationController.text,
      metier: metierController.text,
    );

    setState(() => isEditing = false); // Retour à l'état lecture
    _loadUser(); // Recharger les données
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profil mis à jour ✅')));
  }

  // === Déconnexion ===
  Future<void> _logout() async {
    await _authService.signOut();
    Navigator.pushNamedAndRemoveUntil(context, '/welcome', (r) => false);
  }

  // === Crée un champ de texte réutilisable ===
  Widget _buildTextField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      readOnly: !isEditing, // Lecture seule si pas en mode édition
      decoration: InputDecoration(
        labelText: label,
        // Icone selon le type de champ
        prefixIcon: label == "Nom complet"
            ? const Icon(Icons.person)
            : label == "Téléphone"
            ? const Icon(Icons.phone)
            : label == "Localisation"
            ? const Icon(Icons.location_on)
            : const Icon(Icons.work),
        filled: true,
        fillColor: background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // === Carte du haut avec avatar et nom ===
  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 6))
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: orange.withOpacity(0.15),
            child: const Icon(Icons.person, size: 60, color: orange),
          ),
          const SizedBox(height: 16),
          Text(
            nameController.text.isNotEmpty ? nameController.text : "Utilisateur",
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(_authService.currentUser?.email ?? ""),
        ],
      ),
    );
  }

  // === Carte avec les informations personnelles ===
  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        children: [
          _buildTextField("Nom complet", nameController),
          const SizedBox(height: 12),
          _buildTextField("Téléphone", phoneController),
          const SizedBox(height: 12),
          _buildTextField("Localisation", locationController),
          const SizedBox(height: 12),
          _buildTextField("Métier", metierController),
        ],
      ),
    );
  }

  // === Carte compteur des réservations ===
  Widget _buildReservationsCounter() {
    return FutureBuilder<int>(
      future: _authService.getReservationsCount(),
      builder: (context, snapshot) {
        int count = snapshot.data ?? 0; // Nombre de réservations
        return Container(
          padding: const EdgeInsets.all(18),
          margin: const EdgeInsets.only(top: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.shopping_bag, color: Colors.orange, size: 28),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$count',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  const Text("Réservations", style: TextStyle(fontSize: 14)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // === Bouton de déconnexion ===
  Widget _buildLogoutButton() {
    return ElevatedButton.icon(
      onPressed: _logout,
      icon: const Icon(Icons.logout),
      label: const Text("Se déconnecter"),
      style: ElevatedButton.styleFrom(
        backgroundColor: orange,
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
    );
  }

  // === Construction de l'interface principale ===
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text("Mon Profil"),
        centerTitle: true,
        backgroundColor: orange,
        // Bouton édition ou sauvegarde
        actions: [
          IconButton(
            icon: Icon(isEditing ? Icons.check : Icons.edit),
            onPressed: () {
              if (isEditing) {
                _saveChanges();
              } else {
                setState(() => isEditing = true);
              }
            },
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: orange))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildHeaderCard(),
            const SizedBox(height: 25),
            _buildInfoCard(),
            const SizedBox(height: 25),
            _buildReservationsCounter(),
            const SizedBox(height: 25),
            _buildLogoutButton(),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Libère la mémoire des contrôleurs
    nameController.dispose();
    phoneController.dispose();
    locationController.dispose();
    metierController.dispose();
    super.dispose();
  }
}
