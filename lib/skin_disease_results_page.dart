 import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class SkinDiseaseResultsPage extends StatefulWidget {
  const SkinDiseaseResultsPage({super.key});

  @override
  State<SkinDiseaseResultsPage> createState() => _SkinDiseaseResultsPageState();
}

class _SkinDiseaseResultsPageState extends State<SkinDiseaseResultsPage> {
  String _formatTime(Timestamp? ts) =>
      ts == null ? "--:--" : DateFormat('hh:mm a').format(ts.toDate());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          "AI Skin Assessment Logs",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple[900],
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('attendance')
            .orderBy('checkInTime', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.purple),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          final allDocs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: allDocs.length,
            itemBuilder: (context, index) {
              final doc = allDocs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              final String docId = doc.id; 
              final String studentName = data['studentName'] ?? 'Unknown Student';
              final String myKid = data['myKid'] ?? 'N/A';
              final String date = data['date'] ?? '--';
              final Timestamp? checkInTime = data['checkInTime'] as Timestamp?;
              final String symptomObserved = data['visualSymptomObserved'] ?? 'Clear Skin Layer';
              final String quarantineReason = data['quarantineReason'] ?? '';

              bool isQuarantined = symptomObserved.toLowerCase().contains("quarantine") ||
                  symptomObserved.toLowerCase().contains("anomaly") ||
                  symptomObserved.toLowerCase().contains("symptomatic");

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  studentName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "MyKid ID: $myKid",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isQuarantined ? Colors.red[50] : Colors.green[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              date,
                              style: TextStyle(
                                color: isQuarantined ? Colors.red[900] : Colors.green[900],
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      const Text(
                        "AI Analysis Assessment / Visual Log:",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isQuarantined ? Colors.amber[50] : Colors.grey[50],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isQuarantined ? Colors.amber[200]! : Colors.grey[300]!),
                        ),
                        child: Text(
                          symptomObserved,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                            height: 1.3,
                          ),
                        ),
                      ),
                      if (quarantineReason.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          "Override / Action Log Details:",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color.fromARGB(255, 169, 102, 102),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          quarantineReason,
                          style: TextStyle(fontSize: 13, color: Colors.red[800]),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.access_time, size: 16, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                "Logged at: ${_formatTime(checkInTime)}",
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.purple,
                              side: const BorderSide(color: Colors.purple),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.edit_note, size: 16),
                            label: const Text("Override Status", style: TextStyle(fontSize: 12)),
                            onPressed: () => _showOverrideDialog(docId, studentName, symptomObserved),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, size: 70, color: Colors.purple[200]),
            const SizedBox(height: 16),
            const Text(
              "No Student Data Discovered",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 199, 118, 46),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOverrideDialog(String docId, String targetName, String currentStatus) {
    String quarantineStatus = currentStatus.toLowerCase().contains("quarantine")
        ? "Quarantine"
        : "Not Quarantine";
    final TextEditingController reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Override Status for $targetName"),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: quarantineStatus,
                decoration: const InputDecoration(labelText: "Status Classification", border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: "Not Quarantine", child: Text("Clear / Normal")),
                  DropdownMenuItem(value: "Quarantine", child: Text("Isolate / Needs Quarantine")),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() {
                      quarantineStatus = val;
                    });
                  }
                },
              ),
              if (quarantineStatus == "Quarantine") ...[
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: "Symptom Log Summary Reason",
                    hintText: "e.g., Active spots on arms",
                    border: OutlineInputBorder(),
                  ),
                ),
              ]
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: quarantineStatus == "Not Quarantine" ? Colors.green[700] : Colors.red[800]),
            onPressed: () async {
              try {
                await FirebaseFirestore.instance.collection('attendance').doc(docId).update({
                  'visualSymptomObserved': quarantineStatus == "Not Quarantine"
                      ? "Clear Skin Layer - Cleared via standard attendance tracking."
                      : "AI Skin analysis anomaly warning confirmation match logged by management operator.",
                  'quarantineReason': quarantineStatus == "Not Quarantine" ? "" : reasonController.text.trim(),
                });

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Successfully updated status for $targetName!")),
                );
                Navigator.pop(context);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Execution fault triggered: $e")),
                );
              }
            },
            child: const Text("Save Log Entry", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}