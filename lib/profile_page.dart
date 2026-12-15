import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Add this for date formatting
import 'login_page.dart'; 
import 'attendance_qr_page.dart';
import 'attendance_history_page.dart'; 
import 'health_monitor_page.dart';    

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? familyData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFamilyData();
  }

  // --- NEW: CALENDAR NOTICE BOARD DIALOG ---
  void _showCalendarDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("School Notice Board"),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('school_events')
                .orderBy('timestamp', descending: false)
                .where('timestamp', isGreaterThanOrEqualTo: DateTime.now())
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              if (snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No upcoming events yet."));
              }

              return ListView.builder(
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  var event = snapshot.data!.docs[index];
                  return ListTile(
                    leading: const Icon(Icons.event_note, color: Colors.orange),
                    title: Text(event['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(DateFormat('EEEE, dd MMM yyyy').format((event['timestamp'] as Timestamp).toDate())),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ],
      ),
    );
  }

  Future<void> _loadFamilyData() async {
    if (currentUser == null) return;
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where(Filter.or(
            Filter('father.uid', isEqualTo: currentUser!.uid),
            Filter('mother.uid', isEqualTo: currentUser!.uid),
          ))
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        setState(() {
          familyData = querySnapshot.docs.first.data();
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error loading data: $e");
      setState(() => isLoading = false);
    }
  }

Future<void> _handleLogout(BuildContext context) async {
  await FirebaseAuth.instance.signOut();
  
  // FIX: Explicitly check if this specific context is still mounted
  if (!context.mounted) return; 
  
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (context) => const LoginPage()),
    (route) => false,
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100], 
      appBar: AppBar(
        title: const Text("Student Profile"),
        centerTitle: true,
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _handleLogout(context),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE65100)))
          : familyData == null
              ? const Center(child: Text("No profile data found."))
              : ListView(
                  children: [
                    _buildHeader(
                      familyData!['child']?['name'] ?? "Name Not Found",
                      familyData!['child']?['mykid'] ?? "-",
                    ),

                    const SizedBox(height: 15),

                    _buildMenuCard(Icons.event_available, "Attendance History", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AttendanceHistoryPage(
                            myKid: familyData!['child']?['mykid'] ?? "-",
                          ),
                        ),
                      );
                    }),

                    _buildMenuCard(Icons.qr_code_scanner, "Show QR Code", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AttendanceQrPage(
                            childName: familyData!['child']?['name'] ?? "Unknown",
                            myKid: familyData!['child']?['mykid'] ?? "-",
                          ),
                        ),
                      );
                    }),

                    _buildHealthCard(
                      familyData!['child']?['hasFever'] ?? false, 
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HealthMonitorPage(
                              myKid: familyData!['child']?['mykid'] ?? "-",
                            ),
                          ),
                        );
                      },
                    ),

                    // 4. CALENDAR (NOW CONNECTED TO NOTICE BOARD)
                    _buildMenuCard(Icons.calendar_month, "School Calendar", () {
                      _showCalendarDialog(); // Opens the real-time events list
                    }),
                    
                    const SizedBox(height: 30),
                  ],
                ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildHeader(String name, String mykid) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 55,
            backgroundColor: Color(0xFFFFCC80),
            child: Icon(Icons.person, size: 70, color: Color(0xFFE65100)),
          ),
          const SizedBox(height: 15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              name.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            "MyKid: $mykid",
            style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(IconData icon, String title, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFE65100)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  Widget _buildHealthCard(bool hasFever, {required VoidCallback onTap}) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      elevation: 2,
      color: hasFever ? const Color(0xFFFFEBEE) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: hasFever ? const BorderSide(color: Colors.red, width: 1.5) : BorderSide.none,
      ),
      child: ListTile(
        leading: Icon(
          Icons.health_and_safety, 
          color: hasFever ? Colors.red : const Color(0xFFE65100),
        ),
        title: Text(
          "Health Monitoring",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: hasFever ? Colors.red : Colors.black,
          ),
        ),
        subtitle: Text(
          hasFever ? "WARNING: Fever detected." : "Status: Healthy",
          style: TextStyle(color: hasFever ? Colors.red : Colors.grey[600]),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}