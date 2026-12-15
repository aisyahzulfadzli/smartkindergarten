import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

// Ensure these files exist in your lib folder
import 'login_page.dart';
import 'teacher_scanner_page.dart';
import 'student_list_page.dart';
import 'student_qr_library.dart';
import 'manage_events_page.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  bool _showAllHistory = false;
  String _formatTime(Timestamp? ts) =>
      ts == null ? "--:--" : DateFormat('hh:mm a').format(ts.toDate());

  Future<void> _addSchoolEvent() async {
    DateTime selectedDate = DateTime.now();
    final TextEditingController eventController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Add School Event"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: eventController,
                decoration: const InputDecoration(
                  labelText: "Event Name",
                  hintText: "e.g., School Holiday",
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text("Date: ${DateFormat('dd MMM yyyy').format(selectedDate)}"),
                trailing: const Icon(Icons.calendar_month, color: Colors.orange),
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) setDialogState(() => selectedDate = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[900]),
              onPressed: () async {
                if (eventController.text.isNotEmpty) {
                  try {
                    await FirebaseFirestore.instance.collection('school_events').add({
                      'title': eventController.text,
                      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                      'timestamp': selectedDate,
                    });

                    if (!context.mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(context).pop();
                    messenger.showSnackBar(
                      const SnackBar(content: Text("Event added successfully!")),
                    );
                  } catch (e) {
                    debugPrint("Error: $e");
                  }
                }
              },
              child: const Text("Save", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Teacher Hub"),
        backgroundColor: Colors.orange[900],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (c) => const LoginPage()),
                );
              }
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Icon(Icons.school, size: 70, color: Color(0xFFE65100)),
            const Text(
              "Welcome, Staff",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('attendance')
                  .where('date', isEqualTo: todayDate)
                  .snapshots(),
              builder: (context, snapshot) {
                int present = 0;
                int out = 0;
                if (snapshot.hasData) {
                  present = snapshot.data!.docs.where((d) => d['checkOutTime'] == null).length;
                  out = snapshot.data!.docs.where((d) => d['checkOutTime'] != null).length;
                }
                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      _buildStatCard("In Class", "$present", Colors.green),
                      const SizedBox(width: 10),
                      _buildStatCard("Returned", "$out", Colors.orange),
                    ],
                  ),
                );
              },
            ),

            _buildMenuCard(
              context,
              title: "Attendance Scanner",
              subtitle: "Scan Student QR Code",
              icon: Icons.qr_code_scanner,
              page: const TeacherScannerPage(),
            ),

            _buildMenuCard(
              context,
              title: "Result Skin Disease with AI Prediction",
              subtitle: "Update Quarantine Status Directly",
              icon: Icons.gpp_maybe_rounded,
              page: const ResultSkinDiseasePage(),
            ),

            _buildMenuCard(
              context,
              title: "Student Directory",
              subtitle: "Manage Student Profiles",
              icon: Icons.people_alt,
              page: const StudentListPage(),
            ),
            
            _buildMenuCard(
              context,
              title: "QR Library",
              subtitle: "Generate/Print QR Codes",
              icon: Icons.grid_view_rounded,
              page: const StudentQrLibrary(),
            ),

            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.blue[50],
              child: ListTile(
                leading: const Icon(Icons.event_note, color: Colors.blue),
                title: const Text("Manage Calendar", style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text("View or Delete School Programs"),
                trailing: IconButton(
                  icon: const Icon(Icons.add_circle, color: Colors.blue),
                  onPressed: _addSchoolEvent,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (c) => const ManageEventsPage()),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _showAllHistory ? "Attendance History" : "Recent Scans (Today)",
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _showAllHistory = !_showAllHistory;
                      });
                    },
                    icon: Icon(_showAllHistory ? Icons.today : Icons.history, size: 18),
                    label: Text(_showAllHistory ? "Show Today" : "View History"),
                    style: TextButton.styleFrom(foregroundColor: Colors.orange[900]),
                  ),
                ],
              ),
            ),

            StreamBuilder<QuerySnapshot>(
              stream: _showAllHistory
                  ? FirebaseFirestore.instance
                      .collection('attendance')
                      .orderBy('checkInTime', descending: true)
                      .snapshots()
                  : FirebaseFirestore.instance
                      .collection('attendance')
                      .where('date', isEqualTo: todayDate)
                      .orderBy('checkInTime', descending: true)
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text("No records found.", style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final double temp = double.tryParse(data['temperature']?.toString() ?? "0") ?? 0;
                    final bool isCheckedOut = data['checkOutTime'] != null;
                    String displayTime = "--:--";

                    if (isCheckedOut && data['checkOutTime'] is Timestamp) {
                      displayTime = "OUT: ${_formatTime(data['checkOutTime'] as Timestamp)}";
                    } else if (data['checkInTime'] is Timestamp) {
                      displayTime = "In: ${_formatTime(data['checkInTime'] as Timestamp)}";
                    }

                    final String rawSymptom = data['visualSymptomObserved'] ?? "";
                    final bool isQuarantined = rawSymptom == "Contagious Symptoms Detected";
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isCheckedOut ? Colors.orange[50] : const Color(0xFFFFF3E0),
                          child: Icon(
                            Icons.person,
                            color: isCheckedOut ? Colors.orange[900] : const Color(0xFFE65100),
                          ),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                (data['studentName'] ?? "Student").toString().toUpperCase(),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            if (rawSymptom.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isQuarantined ? Colors.red[100] : Colors.green[100],
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isQuarantined ? "QUARANTINE" : "NORMAL",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isQuarantined ? Colors.red[900] : Colors.green[900],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_showAllHistory)
                               Text("Date: ${data['date']}", style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
                            Text(
                              displayTime,
                              style: TextStyle(
                                fontWeight: isCheckedOut ? FontWeight.bold : FontWeight.normal,
                                color: isCheckedOut ? Colors.orange[900] : Colors.black87,
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Temp: $temp°C",
                                  style: TextStyle(
                                    color: temp >= 37.5 ? Colors.red : Colors.grey[700],
                                    fontSize: 12,
                                  ),
                                ),
                                if (isQuarantined && data['quarantineReason'] != null && data['quarantineReason'].toString().isNotEmpty)
                                  Expanded(
                                    child: Text(
                                      " (${data['quarantineReason']})",
                                      textAlign: TextAlign.end,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, color: Colors.red, fontStyle: FontStyle.italic),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        trailing: Icon(
                          isCheckedOut ? Icons.logout : Icons.login,
                          color: isCheckedOut ? Colors.orange : Colors.green,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withAlpha((0.1 * 255).round()),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha((0.2 * 255).round())),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
            ),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context,
      {required String title, required String subtitle, required IconData icon, required Widget page}) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFFFFF3E0),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFE65100)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => page)),
      ),
    );
  }
}

class ResultSkinDiseasePage extends StatefulWidget {
  const ResultSkinDiseasePage({super.key});

  @override
  State<ResultSkinDiseasePage> createState() => _ResultSkinDiseasePageState();
}

class _ResultSkinDiseasePageState extends State<ResultSkinDiseasePage> {
  final _formKey = GlobalKey<FormState>();
  
  // CHANGED: Track selected item via student String ID instead of whole object Map
  String? _selectedStudentId; 
  String? _selectedStudentName;
  
  String _quarantineStatus = "Not Quarantine";
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: const Text("Skin Diagnostic Management"),
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Update Quarantine Status",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFE65100)),
              ),
              const SizedBox(height: 8),
              const Text(
                "Select a child from today's log entries and assign whether they should be isolated.",
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 24),

              const Text("Select Student Name:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('attendance')
                    .where('date', isEqualTo: todayDate)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator(color: Colors.orange);
                  }
                  
                  var documents = snapshot.data!.docs;
                  if (documents.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                      child: const Text("No students scanned into school check-in logs today.", style: TextStyle(color: Colors.grey)),
                    );
                  }

                  List<Map<String, String>> studentPairs = [];
                  Set<String> seenMyKids = {};

                  for (var doc in documents) {
                    String name = (doc['studentName'] ?? "Unknown Student").toString();
                    String myKid = (doc['myKid'] ?? "").toString();
                    if (myKid.isNotEmpty && !seenMyKids.contains(myKid)) {
                      seenMyKids.add(myKid);
                      studentPairs.add({"name": name, "myKid": myKid});
                    }
                  }

                  // SAFEGUARD: Verify if current selection ID exists inside newly built array
                  bool exists = studentPairs.any((pair) => pair["myKid"] == _selectedStudentId);

                  return DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    initialValue: exists ? _selectedStudentId : null,
                    hint: const Text("Choose Student Name"),
                    items: studentPairs.map((pair) {
                      return DropdownMenuItem<String>(
                        value: pair["myKid"], // Assign unique string ID as value
                        child: Text(pair["name"]!.toUpperCase()),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedStudentId = val;
                        // Grab corresponding map entry name to store string values smoothly
                        final selectedPair = studentPairs.firstWhere((p) => p["myKid"] == val);
                        _selectedStudentName = selectedPair["name"];
                      });
                    },
                    validator: (value) => value == null ? 'Please choose a student' : null,
                  );
                },
              ),
              const SizedBox(height: 24),

              const Text("Select Isolation Directives Strategy:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                initialValue: _quarantineStatus,
                items: ["Not Quarantine", "Quarantine Case Detected"].map((status) {
                  return DropdownMenuItem<String>(
                    value: status,
                    child: Text(status),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _quarantineStatus = val!;
                    if (_quarantineStatus == "Not Quarantine") {
                      _reasonController.clear();
                    }
                  });
                },
              ),
              
              if (_quarantineStatus == "Quarantine Case Detected") ...[
                const SizedBox(height: 24),
                const Text("Reason for Quarantine:", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: "e.g., HFMD symptoms observed, active rash lines.",
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (value) {
                    if (_quarantineStatus == "Quarantine Case Detected" && (value == null || value.trim().isEmpty)) {
                      return 'Please type a reason explaining why the student requires isolation';
                    }
                    return null;
                  },
                ),
              ],
              
              const SizedBox(height: 35),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE65100),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    if (!_formKey.currentState!.validate() || _selectedStudentId == null) return;

                    try {
                      String targetMyKid = _selectedStudentId!;
                      String targetName = _selectedStudentName ?? "Student";

                      var searchSnapshot = await FirebaseFirestore.instance
                          .collection('attendance')
                          .where('myKid', isEqualTo: targetMyKid)
                          .where('date', isEqualTo: todayDate)
                          .limit(1)
                          .get();
                          
                      if (searchSnapshot.docs.isNotEmpty) {
                        String docId = searchSnapshot.docs.first.id;
                        await FirebaseFirestore.instance.collection('attendance').doc(docId).update({
                          'visualSymptomObserved': _quarantineStatus == "Not Quarantine" ? "Healthy Skin" : "Contagious Symptoms Detected",
                          'aiHealthDiagnosis': _quarantineStatus == "Not Quarantine" 
                              ? "AI Assessment indicates localized irritation without high risk vectors. Safe for standard attendance tracking." 
                              : "AI Skin analysis anomaly warning confirmation match logged by management operator. Child reassigned status into quarantine clearance tier.",
                          'quarantineReason': _quarantineStatus == "Not Quarantine" ? "" : _reasonController.text.trim(),
                        });
                        
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Successfully updated status for $targetName!")),
                        );
                        Navigator.pop(context);
                      } else {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("No tracking records discovered for this student reference ID today.")),
                        );
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Execution fault triggered: $e")),
                      );
                    }
                  },
                  child: const Text("Save Log Entry", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}