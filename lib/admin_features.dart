 import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class AdminFeaturesScreen extends StatefulWidget {
  const AdminFeaturesScreen({super.key});

  @override
  State<AdminFeaturesScreen> createState() => _AdminFeaturesScreenState();
}

class _AdminFeaturesScreenState extends State<AdminFeaturesScreen> {
  final Color brandOrange = const Color(0xFFED5500); // Matches your orange theme
  final _formKey = GlobalKey<FormState>();
  
  String _childName = '';
  String _parentEmail = '';
  String _generatedCode = '';
  bool _qrGenerated = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: brandOrange,
        title: const Text('New Admin & AI Registration Hub', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= SECTION 1: AI PREDICTION ALERT =================
            Text('🤖 AI Health Analytics Engine', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[800])),
            const SizedBox(height: 10),
            Card(
              color: Colors.red[50],
              elevation: 2,
              child: const Padding(
                padding: EdgeInsets.all(20.0),
                child: ListTile(
                  leading: Icon(Icons.psychology, color: Colors.red, size: 40),
                  title: Text('Fever Cluster Anomaly Detected', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                  subtitle: Text('AI analysis of K3 Pro data trends predicts a 14% attendance drop risk for Class 1-A over the next 48 hours based on historic kindergarten infection spikes.'),
                ),
              ),
            ),
            const SizedBox(height: 40),

            // ================= SECTION 2: PARENT REGISTRATION =================
            Text('📝 Parent Registration (@aulid.com)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[800])),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        decoration: const InputDecoration(labelText: 'Child Full Name', prefixIcon: Icon(Icons.child_care)),
                        onChanged: (val) => _childName = val,
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        decoration: const InputDecoration(labelText: 'Parent Email Address', prefixIcon: Icon(Icons.email)),
                        onChanged: (val) => _parentEmail = val,
                      ),
                      const SizedBox(height: 25),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: brandOrange, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15)),
                        onPressed: () {
                          // Requirement Check: Must contain @aulid.com
                          if (_parentEmail.trim().toLowerCase().contains('@aulid.com')) {
                            setState(() {
                              _generatedCode = 'AULID-${_childName.toUpperCase().replaceAll(' ', '')}-${_childName.hashCode.abs().toString().substring(0, 4)}';
                              _qrGenerated = true;
                            });
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(backgroundColor: Colors.red, content: Text('Error: Email domain must be @aulid.com')),
                            );
                          }
                        },
                        child: const Text('Register & Auto-Generate Attendance QR', style: TextStyle(color: Colors.white, fontSize: 16)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // ================= SECTION 3: GENERATED QR CODE DISPLAY =================
            if (_qrGenerated) ...[
              const SizedBox(height: 25),
              Card(
                color: Colors.orange[50],
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Registration Completed!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                          const SizedBox(height: 10),
                          Text('Assigned Student ID: $_generatedCode', style: const TextStyle(fontSize: 16)),
                        ],
                      ),
                      QrImageView(
                        data: _generatedCode,
                        version: QrVersions.auto,
                        size: 160.0,
                      ),
                    ],
                  ),
                ),
              )
            ]
          ],
        ),
      ),
    );
  }
}