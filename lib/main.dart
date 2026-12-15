import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'login_page.dart';
import 'firebase_options.dart';

void main() async {
  // Ensures Flutter framework is ready before starting Firebase
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase connection
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    // 🛠️ CORRECT WEB LONG-POLLING PROPERTIES
    // This uses the correct Flutter web-prefixed parameters to force 
    // standard HTTP communication and prevent the 'net::ERR_CONNECTION_CLOSED' stream error.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      webExperimentalForceLongPolling: true, // 👈 Fixes the closed stream error
    );

    print("✅ SUCCESS: Firebase initialized successfully!");
  } catch (e) {
    print("❌ ERROR: Firebase failed to initialize: $e");
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Kindergarten',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.orange,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE65100),
          primary: const Color(0xFFE65100),
        ),
        useMaterial3: true,
      ),
      home: const LoginPage(), 
    );
  }
}