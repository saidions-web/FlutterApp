import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../services/auth_service.dart';

class ReservationScreen extends StatefulWidget {
  final Map<String, dynamic> provider;

  const ReservationScreen({super.key, required this.provider});

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  bool _isBooking = false;
  bool _showForm = false;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  static const Color primaryOrange = Color(0xFFFFA726);
  static const Color bgColor = Color(0xFFF8F6F1);

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now().add(const Duration(days: 1));
    _updateDateText();
  }

  void _updateDateText() {
    if (_selectedDate != null) {
      final day = _selectedDate!.day.toString().padLeft(2, '0');
      final month = _selectedDate!.month.toString().padLeft(2, '0');
      final year = _selectedDate!.year.toString();
      _dateController.text = '$day/$month/$year';
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? tomorrow,
      firstDate: tomorrow,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _updateDateText();
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _timeController.text = picked.format(context);
      });
    }
  }

  Future<Position> _getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw 'La localisation est désactivée.';

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw 'Permission localisation refusée.';
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw 'Permission refusée définitivement.';
    }

    return await Geolocator.getCurrentPosition();
  }

  Future<String> _getAddressFromPosition(Position pos) async {
    List<Placemark> placemarks = await placemarkFromCoordinates(pos.latitude, pos.longitude);

    if (placemarks.isEmpty) return 'Position inconnue';

    final place = placemarks.first;
    final parts = <String>[];
    if (place.street?.isNotEmpty == true) parts.add(place.street!);
    if (place.locality?.isNotEmpty == true) parts.add(place.locality!);
    if (place.country?.isNotEmpty == true) parts.add(place.country!);
    return parts.join(', ');
  }

  Future<Map<String, double>?> _getLocationFromAddress(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address, localeIdentifier: 'fr_FR');
      if (locations.isNotEmpty) {
        final loc = locations.first;
        return {'latitude': loc.latitude, 'longitude': loc.longitude};
      }
    } catch (e) {}
    return null;
  }

  Future<void> _fillCurrentLocation() async {
    try {
      final pos = await _getCurrentPosition();
      final address = await _getAddressFromPosition(pos);

      setState(() {
        _locationController.text = address;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur : $e")));
    }
  }

  Future<void> _confirmBooking() async {
    if (!_formKey.currentState!.validate()) return;

    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vous devez être connecté.')));
      return;
    }

    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sélectionnez une heure.')));
      return;
    }

    final addressText = _locationController.text.trim();
    if (addressText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez entrer une localisation.')));
      return;
    }

    setState(() => _isBooking = true);

    try {
      final provider = widget.provider;
      final double price = double.tryParse(provider['price'].toString()) ?? 0.0;

      final DateTime fullDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      Map<String, double> location;
      final addressLocation = await _getLocationFromAddress(addressText);
      if (addressLocation != null) {
        location = addressLocation;
      } else {
        final pos = await _getCurrentPosition();
        location = {'latitude': pos.latitude, 'longitude': pos.longitude};
      }

      await FirebaseFirestore.instance.collection('reservations').add({
        'userId': user.uid,
        'providerId': provider['id'],
        'providerName': provider['name'] ?? '',
        'service': provider['service'] ?? '',
        'category': provider['category'] ?? '',
        'price': price,
        'locationText': addressText,
        'location': location,
        'dateTime': fullDateTime,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Réservation confirmée !')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    } finally {
      if (mounted) setState(() {
        _isBooking = false;
        _showForm = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;

    final String providerName = provider['name'] ?? '';
    final String service = provider['service'] ?? '';
    final String category = provider['category'] ?? '';
    final double rawPrice = double.tryParse(provider['price'].toString()) ?? 0.0;
    final String formattedPrice = '${rawPrice.toInt()} DNT';

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text('Réserver', style: TextStyle(color: Colors.white)),
        backgroundColor: primaryOrange,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            shadowColor: Colors.black26,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(providerName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('$service • $category', style: TextStyle(color: Colors.grey[700], fontSize: 16)),
                  const SizedBox(height: 12),

                  // PRIX UNIQUEMENT (plus de téléphone)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formattedPrice,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryOrange),
                      ),
                      const SizedBox(), // Remplace l'ancien téléphone
                    ],
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => setState(() => _showForm = !_showForm),
              icon: Icon(_showForm ? Icons.close : Icons.edit),
              label: Text(_showForm ? 'Masquer le formulaire' : 'Réserver via application'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryOrange,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 5,
              ),
            ),
          ),

          if (_showForm) ...[
            const SizedBox(height: 24),
            Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              shadowColor: Colors.black26,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Détails de la réservation',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryOrange)),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _dateController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Date *',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey[100],
                          suffixIcon: const Icon(Icons.calendar_today),
                        ),
                        validator: (value) => value!.isEmpty ? 'La date est obligatoire' : null,
                        onTap: () => _selectDate(context),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _timeController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Heure *',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey[100],
                          suffixIcon: const Icon(Icons.access_time),
                        ),
                        validator: (value) => value!.isEmpty ? 'L\'heure est obligatoire' : null,
                        onTap: () => _selectTime(context),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _locationController,
                        decoration: InputDecoration(
                          labelText: 'Localisation *',
                          hintText: "Entrez votre adresse...",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey[100],
                          suffixIcon: const Icon(Icons.location_on),
                        ),
                        validator: (value) => value!.isEmpty ? 'Veuillez entrer une localisation' : null,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _fillCurrentLocation,
                          icon: const Icon(Icons.my_location),
                          label: const Text("Utiliser ma position actuelle"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black87,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isBooking ? null : _confirmBooking,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryOrange,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isBooking
                              ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Confirmer la réservation', style: TextStyle(fontSize: 16, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _dateController.dispose();
    _timeController.dispose();
    _locationController.dispose();
    super.dispose();
  }
}
