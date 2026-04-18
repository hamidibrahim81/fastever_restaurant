import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart'; // ✅ Ensure this import is correct for your file structure

class ProfileScreen extends StatefulWidget {
  final String restaurantId;
  const ProfileScreen({super.key, required this.restaurantId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _prepTimeController = TextEditingController();

  bool _isEditing = false;

  // ✅ Toggle Status (Open/Closed)
  void _toggleStatus(bool currentStatus) async {
    await FirebaseFirestore.instance
        .collection('restaurants')
        .doc(widget.restaurantId)
        .update({'status': currentStatus ? 'closed' : 'open'});
  }

  // ✅ Update Profile Data
  void _updateProfile() async {
    await FirebaseFirestore.instance
        .collection('restaurants')
        .doc(widget.restaurantId)
        .update({
      'name': _nameController.text.trim(),
      'phone number ': _phoneController.text.trim(), // Matches your DB space
      'prepTime': int.tryParse(_prepTimeController.text) ?? 20,
    });
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Profile Updated")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Restaurant Profile"),
        backgroundColor: const Color(0xFF1A1E43),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () async {
              // ✅ FIXED LOGOUT LOGIC
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          )
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('restaurants')
            .doc(widget.restaurantId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          var data = snapshot.data!.data() as Map<String, dynamic>;
          bool isOpen = data['status'] == 'open';

          // Pre-fill controllers only when not editing
          if (!_isEditing) {
            _nameController.text = data['name'] ?? '';
            _phoneController.text = data['phone number '] ?? '';
            _prepTimeController.text = data['prepTime'].toString();
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // 🟢 STATUS CARD
                Card(
                  color: isOpen ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                  child: ListTile(
                    title: Text(
                      "Store Status: ${data['status'].toString().toUpperCase()}",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    trailing: Switch(
                      value: isOpen,
                      activeColor: Colors.green,
                      onChanged: (val) => _toggleStatus(!val),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 📝 EDITABLE FIELDS
                _buildProfileField("Restaurant Name", _nameController, Icons.store),
                _buildProfileField("Phone Number", _phoneController, Icons.phone),
                _buildProfileField("Avg. Prep Time (mins)", _prepTimeController, Icons.timer, isNumber: true),

                const SizedBox(height: 30),

                if (_isEditing)
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _updateProfile,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                          child: const Text("SAVE CHANGES"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      TextButton(
                        onPressed: () => setState(() => _isEditing = false),
                        child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _isEditing = true),
                      icon: const Icon(Icons.edit, color: Colors.orange),
                      label: const Text("EDIT PROFILE", style: TextStyle(color: Colors.orange)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.orange)),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileField(String label, TextEditingController controller, IconData icon, {bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        enabled: _isEditing,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.orangeAccent),
          prefixIcon: Icon(icon, color: Colors.white54),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}