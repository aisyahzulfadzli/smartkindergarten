//import 'admin_features.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentDetailsPage extends StatefulWidget {
  final Map<String, dynamic> data;

  const StudentDetailsPage({super.key, required this.data});

  @override
  State<StudentDetailsPage> createState() => _StudentDetailsPageState();
}

class _StudentDetailsPageState extends State<StudentDetailsPage> {
  bool _showFatherPassword = false;
  bool _showMotherPassword = false;

  // --- HELPER TO GET STUDENT NAME ---
  String get _getStudentName {
    if (widget.data['child'] != null && widget.data['child']['name'] != null) {
      return widget.data['child']['name'].toString();
    }
    return widget.data['name']?.toString() ?? widget.data['studentName']?.toString() ?? "Student Details";
  }

  // --- HELPER TO GET MYKID ---
  String get _getMyKid {
    if (widget.data['child'] != null && widget.data['child']['mykid'] != null) {
      return widget.data['child']['mykid'].toString();
    }
    return widget.data['myKid']?.toString() ?? widget.data['mykid']?.toString() ?? "Not provided";
  }

  // --- DELETE LOGIC ---
  Future<void> _confirmDelete() async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Student?"),
        content: const Text("This will permanently remove this student and all parent data. This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("CANCEL")),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("DELETE", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        // Use 'uid' or 'id' if 'uid' is missing
        String? docId = widget.data['uid'] ?? widget.data['id']; 

        if (docId != null) {
          await FirebaseFirestore.instance.collection('users').doc(docId).delete();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Student deleted successfully"), backgroundColor: Colors.green)
          );
          if (mounted) Navigator.pop(context); 
        } else {
          throw "User ID not found";
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red)
        );
      }
    }
  }

  // --- URL LAUNCHERS ---
  Future<void> _callParent(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final Uri url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  Future<void> _messageWhatsApp(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    String formatted = phone.replaceAll(RegExp(r'[^0-9]'), ''); // Clean non-numbers
    if (formatted.startsWith('0')) formatted = '60${formatted.substring(1)}';
    final Uri url = Uri.parse("https://wa.me/$formatted");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getStudentName.toUpperCase()), // Updated Title
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _confirmDelete,
            tooltip: "Delete Student",
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildSection("1. Child's Particulars", [
              _infoRow("MyKid", _getMyKid), // Updated Row
              _infoRow("Gender", widget.data['child']?['gender'] ?? widget.data['gender']),
              _infoRow("DOB", widget.data['child']?['dob'] ?? widget.data['dob']),
              _infoRow("Race", widget.data['child']?['race'] ?? widget.data['race']),
            ]),
            const SizedBox(height: 20),
            _buildSection("2. Father's Particulars", [
              _infoRow("Name", widget.data['father']?['name'] ?? widget.data['fatherName']),
              _infoRow("Phone", widget.data['father']?['phone'] ?? widget.data['fatherPhone'], isContact: true),
              _infoRow("Email", widget.data['father']?['email'] ?? widget.data['fatherEmail']),
              _passwordRow("Password", widget.data['father']?['password'], _showFatherPassword, () {
                setState(() => _showFatherPassword = !_showFatherPassword);
              }),
            ]),
            const SizedBox(height: 20),
            _buildSection("3. Mother's Particulars", [
              _infoRow("Name", widget.data['mother']?['name'] ?? widget.data['motherName']),
              _infoRow("Phone", widget.data['mother']?['phone'] ?? widget.data['motherPhone'], isContact: true),
              _infoRow("Email", widget.data['mother']?['email'] ?? widget.data['motherEmail']),
              _passwordRow("Password", widget.data['mother']?['password'], _showMotherPassword, () {
                setState(() => _showMotherPassword = !_showMotherPassword);
              }),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFE65100))),
        const Divider(thickness: 1.5),
        ...rows,
      ],
    );
  }

  Widget _infoRow(String label, dynamic value, {bool isContact = false}) {
    String displayValue = value?.toString() ?? "Not provided";
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text("$label:", style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(displayValue)),
          if (isContact && value != null && displayValue != "Not provided") ...[
            IconButton(icon: const Icon(Icons.phone, color: Colors.green), onPressed: () => _callParent(displayValue)),
            IconButton(icon: const Icon(Icons.message, color: Colors.blue), onPressed: () => _messageWhatsApp(displayValue)),
          ]
        ],
      ),
    );
  }

  Widget _passwordRow(String label, dynamic value, bool isVisible, VoidCallback onToggle) {
    String displayValue = value?.toString() ?? "Not provided";
    if (!isVisible && value != null) displayValue = "••••••••";

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text("$label:", style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(displayValue)),
          if (value != null)
            IconButton(
              icon: Icon(isVisible ? Icons.visibility : Icons.visibility_off, color: Colors.grey),
              onPressed: onToggle,
            ),
        ],
      ),
    );
  }
}