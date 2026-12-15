import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AttendanceHistoryPage extends StatelessWidget {
  final String myKid;
  const AttendanceHistoryPage({super.key, required this.myKid});

  Future<String> _getStudentName() async {
    try {
      // UPDATED: Search matches your database structure 'child.mykid'
      var query = await FirebaseFirestore.instance
          .collection('users')
          .where('child.mykid', isEqualTo: myKid.trim())
          .limit(1)
          .get();
          
      if (query.docs.isNotEmpty) {
        var userData = query.docs.first.data();
        // UPDATED: Extraction matches nested 'child.name'
        return userData['child']?['name']?.toString().toUpperCase() ?? "UNKNOWN";
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
    return "STUDENT: $myKid";
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return "--:--";
    return DateFormat('hh:mm a').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Attendance History"), 
        backgroundColor: const Color(0xFFE65100),
      ),
      body: Column(
        children: [
          // Student Header Section
          FutureBuilder<String>(
            future: _getStudentName(),
            builder: (context, snapshot) {
              return Container(
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                color: Colors.white,
                child: Column(
                  children: [
                    Text(
                      snapshot.data ?? "Loading...", 
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
                    ),
                    const SizedBox(height: 4),
                    Text("ID: $myKid", style: const TextStyle(color: Colors.grey, fontSize: 16)),
                  ],
                ),
              );
            },
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('attendance')
                  .where('myKid', isEqualTo: myKid) // Querying by the stored ID
                  .orderBy('checkInTime', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                var records = snapshot.data?.docs ?? [];
                if (records.isEmpty) {
                  return const Center(child: Text("No history records found for this student."));
                }

                return ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    var data = records[index].data() as Map<String, dynamic>;
                    Timestamp? checkIn = data['checkInTime'] as Timestamp?;
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        title: Text(
                          checkIn != null 
                            ? DateFormat('EEEE, d MMM yyyy').format(checkIn.toDate())
                            : "Unknown Date",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Row(
                            children: [
                              const Icon(Icons.login, size: 16, color: Colors.green),
                              const SizedBox(width: 4),
                              Text("IN: ${_formatTime(data['checkInTime'])}"),
                              const SizedBox(width: 16),
                              const Icon(Icons.logout, size: 16, color: Colors.red),
                              const SizedBox(width: 4),
                              Text("OUT: ${_formatTime(data['checkOutTime'])}"),
                            ],
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "${data['temperature'] ?? '--'}°C",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold, 
                                color: Colors.blueGrey,
                                fontSize: 16
                              ),
                            ),
                            const Text("Temp", style: TextStyle(fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}