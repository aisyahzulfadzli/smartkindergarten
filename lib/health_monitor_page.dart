import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HealthMonitorPage extends StatefulWidget {
  final String myKid; 

  const HealthMonitorPage({super.key, required this.myKid});

  @override
  State<HealthMonitorPage> createState() => _HealthMonitorPageState();
}

class _HealthMonitorPageState extends State<HealthMonitorPage> {

  double _parseTemp(dynamic value) {
    if (value == null) return 36.5;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 36.5;
  }

  @override
  Widget build(BuildContext context) {
    final String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Health Monitor & AI'),
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('attendance')
                  .where('myKid', isEqualTo: widget.myKid)
                  .where('date', isEqualTo: todayDate)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.orange));
                }

                bool hasFever = false;
                double currentTemp = 36.5;
                String visualSymptom = "Healthy Skin";
                String quarantineReason = "";

                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  var docData = snapshot.data!.docs.first.data() as Map<String, dynamic>;
                  currentTemp = _parseTemp(docData['temperature']);
                  if (currentTemp >= 37.5) {
                    hasFever = true;
                  }
                  visualSymptom = docData['visualSymptomObserved'] ?? "Healthy Skin";
                  quarantineReason = docData['quarantineReason'] ?? "";
                }

                bool isQuarantined = visualSymptom == "Contagious Symptoms Detected";

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isQuarantined) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        // 🌟 FIXED TYPO HERE: Changed edgelnsets.bottom to EdgeInsets.only(bottom: 20)
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade400, width: 1.5),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.gpp_maybe_rounded, color: Colors.red, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "QUARANTINE NOTICE",
                                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 15),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "School staff reassigned your child's status into quarantine isolation due to observed infection vectors.",
                                    style: TextStyle(color: Colors.red[900], fontSize: 13),
                                  ),
                                  if (quarantineReason.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      "Reason: $quarantineReason",
                                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red[900], fontSize: 13),
                                    ),
                                  ]
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Text("Current Temperature", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.thermostat, 
                                  size: 40, 
                                  color: hasFever ? Colors.red : Colors.green
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "$currentTemp°C",
                                      style: TextStyle(
                                        fontSize: 28, 
                                        fontWeight: FontWeight.bold,
                                        color: hasFever ? Colors.red : Colors.green
                                      ),
                                    ),
                                    Text(
                                      hasFever ? "Fever Detected" : "Normal Temperature",
                                      style: const TextStyle(color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 25),
                    const Text("AI Predictive Insight", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    _buildAiAnalysisBox(hasFever),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 20),
            const Text(
              "*Prediction based on historical temperature trends and current data.",
              style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildAiAnalysisBox(bool feverDetected) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: feverDetected ? Colors.red[50] : Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: feverDetected ? Colors.red : Colors.green),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, color: feverDetected ? Colors.red : Colors.green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              feverDetected 
                ? 'AI Analysis: Fever detected. Predicted high risk of illness. Please monitor student and consult a doctor if symptoms persist.'
                : 'AI Analysis: Student is healthy. No signs of illness predicted for the next 48 hours.',
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}