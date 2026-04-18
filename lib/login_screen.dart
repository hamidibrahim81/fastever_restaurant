import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'main_navigation.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkAlreadyLoggedIn();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  // ✅ FCM TOKEN LOGIC WITH FULL DEBUGGING
  Future<void> _setupFCM(String restaurantId) async {
    print("🚀 _setupFCM STARTED for: $restaurantId");
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print("📊 Permission Status: ${settings.authorizationStatus}");

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      String? token = await messaging.getToken();
      print("🔥 FCM TOKEN: $token");

      if (token != null) {
        await _updateTokenInFirestore(restaurantId, token);
      } else {
        print("❌ ERROR: FCM Token is NULL. Check Firebase Config/Google Play Services.");
      }

      messaging.onTokenRefresh.listen((newToken) {
        print("🔄 FCM Token Refreshed: $newToken");
        _updateTokenInFirestore(restaurantId, newToken);
      });
    } else {
      print("🚫 FCM Permission Denied by user.");
    }
  }

  Future<void> _updateTokenInFirestore(String docId, String token) async {
    try {
      print("📡 Attempting Firestore Write to restaurants/$docId");
      // ✅ FIXED: Using .set with merge:true to ensure it creates the field if it doesn't exist
      await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(docId)
          .set({'fcmToken': token}, SetOptions(merge: true));
      print("✅ SUCCESS: fcmToken saved to Firestore!");
    } catch (e) {
      print("❌ FIRESTORE ERROR: $e");
    }
  }

  void _checkAlreadyLoggedIn() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      print("🤖 Auto-login detected for UID: ${user.uid}");
      final snapshot = await FirebaseFirestore.instance
          .collection('restaurants')
          .where('authUid', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty && mounted) {
        final restaurantId = snapshot.docs.first.id;
        print("✅ Found Restaurant ID: $restaurantId");
        await _setupFCM(restaurantId);

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MainNavigation(restaurantId: restaurantId),
          ),
        );
      } else {
        print("⚠️ Logged in user has no matching restaurant document.");
      }
    }
  }

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showSnackBar("Enter email & password");
      return;
    }

    setState(() => _isLoading = true);
    print("🔑 Attempting Login for: ${_emailController.text.trim()}");

    try {
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final uid = userCredential.user!.uid;
      print("🔓 Auth Success. UID: $uid");

      final query = await FirebaseFirestore.instance
          .collection('restaurants')
          .where('authUid', isEqualTo: uid)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final restaurantId = query.docs.first.id;
        print("✅ Match Found! restaurantId: $restaurantId");

        await _setupFCM(restaurantId);

        if (!mounted) return;
        _showSnackBar("Welcome!", isError: false);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MainNavigation(restaurantId: restaurantId),
          ),
        );
      } else {
        print("❌ No restaurant document found for this UID.");
        await FirebaseAuth.instance.signOut();
        _showSnackBar("Not a registered restaurant");
      }
    } on FirebaseAuthException catch (e) {
      print("❌ AUTH ERROR: ${e.code} - ${e.message}");
      _showSnackBar(e.message ?? "Login failed");
    } catch (e) {
      print("❌ UNKNOWN ERROR: $e");
      _showSnackBar("Something went wrong");
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _showSnackBar(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            children: [
              const Text(
                "FASTever",
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 50),
              _buildInputField(
                controller: _emailController,
                hint: "Email",
                icon: Icons.email,
              ),
              const SizedBox(height: 20),
              _buildInputField(
                controller: _passwordController,
                hint: "Password",
                icon: Icons.lock,
                isPassword: true,
              ),
              const SizedBox(height: 40),
              _isLoading
                  ? const CircularProgressIndicator(color: Colors.orange)
                  : SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "LOGIN",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.orange),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}