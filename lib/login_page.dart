import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. CRITICAL IMPORT FOR INITIALIZATION
import 'package:firebase_auth/firebase_auth.dart';
import 'profile_page.dart';
import 'sign_up_page.dart';
import 'teacher_dashboard.dart'; // IMPORT THE NEW DASHBOARD

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;

  Future<void> _handleLogin() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError("Please fill in all fields");
      return;
    }

    // Show Loading Spinner Immediately
    showDialog(
      context: context, 
      barrierDismissible: false, 
      builder: (context) => const Center(child: CircularProgressIndicator(color: Color(0xFFE65100)))
    );

    // --- 2. PLAN B EMERGENCY FIREBASE ENGINE INITIALIZATION ---
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: "AIzaSyAln-AnEmMLgPSLHYG3fIYvJ_opDTANzyI",
            appId: "1:470592069704:android:af075b4ef5ff448958b87d",
            messagingSenderId: "470592069704",
            projectId: "smart-kindergarten-59c67",
            storageBucket: "smart-kindergarten-59c67.firebasestorage.app",
          ),
        );
        debugPrint("✅ Alternative Setup Success: Firebase connected via Button Event!");
      }
    } catch (e) {
      debugPrint("Firebase connection status check: $e");
    }
    // ---------------------------------------------------------

    try {
      // 3. Perform Authentication Now That The Engine Has Been Forced Alive
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // --- REDIRECT LOGIC ---
      if (email.endsWith('@staffaulid.com')) {
        // Teachers go to the Hub
        Navigator.pushReplacement(
          context, 
          MaterialPageRoute(builder: (context) => const TeacherDashboard())
        );
      } else {
        // Parents go to their Profile
        Navigator.pushReplacement(
          context, 
          MaterialPageRoute(builder: (context) => const ProfilePage())
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      _showError("Login Failed: Incorrect email or password.");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 80.0),
        child: Column(
          children: [
            const Icon(Icons.school, size: 100, color: Color(0xFFE65100)),
            const SizedBox(height: 20),
            const Text("Smart Kindergarten", 
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFFE65100))),
            const SizedBox(height: 50),
            TextField(
              controller: _emailController, 
              decoration: const InputDecoration(
                labelText: "Email Address", 
                prefixIcon: Icon(Icons.email, color: Color(0xFFE65100)), 
                border: OutlineInputBorder()
              )
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController, 
              obscureText: !_isPasswordVisible, 
              decoration: InputDecoration(
                labelText: "Password", 
                prefixIcon: const Icon(Icons.lock, color: Color(0xFFE65100)), 
                suffixIcon: IconButton(
                  icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off), 
                  onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible)
                ), 
                border: const OutlineInputBorder()
              )
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _handleLogin, 
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 55), 
                backgroundColor: const Color(0xFFE65100)
              ), 
              child: const Text("LOGIN", 
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))
            ),
            const SizedBox(height: 25),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SignUpPage())), 
              child: const Text("Sign Up Now", 
                style: TextStyle(color: Color(0xFFE65100), fontWeight: FontWeight.bold))
            ),
          ],
        ),
      ),
    );
  }
}