import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';

class ReservationsHistoryScreen extends StatelessWidget {
  const ReservationsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = AuthService().currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Historique des Réservations"),
        backgroundColor: Colors.orange,
      ),
      body: userId == null
          ? const Center(child: Text("Utilisateur non connecté"))
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('reservations')
            .where('userId', isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "Aucune réservation pour le moment.",
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          final reservations = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reservations.length,
            itemBuilder: (context, index) {
              final r = reservations[index].data() as Map<String, dynamic>;
              final docId = reservations[index].id; // Id du document
              final status = r['status'] ?? 'pending';
              final providerName = r['providerName'] ?? 'Prestataire inconnu';
              final service = r['service'] ?? 'Service inconnu';
              final category = r['category'] ?? 'Catégorie inconnue';
              final price = r['price'] ?? 0;

              String formattedDate = '';
              if (r['createdAt'] != null && r['createdAt'] is Timestamp) {
                final date = (r['createdAt'] as Timestamp).toDate();
                formattedDate =
                "${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} à ${_twoDigits(date.hour)}:${_twoDigits(date.minute)}";
              }

              return Card(
                elevation: 3,
                shadowColor: Colors.orangeAccent.withOpacity(0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.shopping_bag, color: Colors.orange),
                  title: Text(
                    providerName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      "$service • $category\nStatut : $status\n${formattedDate.isNotEmpty ? "Créé le $formattedDate" : ""}",
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "$price€",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (status != 'cancelled')
                        GestureDetector(
                          onTap: () => _confirmCancel(context, docId),
                          child: const Text(
                            "Annuler",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                    ],
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Formatte un entier sur deux chiffres (ex: 5 → "05")
  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  /// Dialog pour confirmer l'annulation
  void _confirmCancel(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Annuler la réservation"),
        content: const Text("Êtes-vous sûr de vouloir annuler cette réservation ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Non"),
          ),
          ElevatedButton(
            onPressed: () async {
              // Option 1: Supprimer la réservation
              await FirebaseFirestore.instance
                  .collection('reservations')
                  .doc(docId)
                  .update({'status': 'cancelled'}); // ou delete() si tu veux supprimer
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Réservation annulée")),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Oui"),
          ),
        ],
      ),
    );
  }
}
