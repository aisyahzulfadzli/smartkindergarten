// attendance_qr_page.dart
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class AttendanceQrPage extends StatelessWidget {
  final String childName;
  final String myKid;

  const AttendanceQrPage({super.key, required this.childName, required this.myKid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Student QR Code"), backgroundColor: Colors.orange[900]),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(childName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            QrImageView(
              data: myKid, // The scanner will read this ID
              version: QrVersions.auto,
              size: 250.0,
            ),
            const SizedBox(height: 20),
            const Text("Show this to the teacher during drop-off/pick-up"),
          ],
        ),
      ),
    );
  }
}