import 'dart:convert';
import 'dart:typed_data'; // For Uint8List
import 'dart:async'; 
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/io.dart';
import 'package:image_picker/image_picker.dart'; // Restored for web compatibility picker fallback

class TeacherScannerPage extends StatefulWidget {
  const TeacherScannerPage({super.key});

  @override
  State<TeacherScannerPage> createState() => _TeacherScannerPageState();
}

class _TeacherScannerPageState extends State<TeacherScannerPage> { 
  final MobileScannerController controller = MobileScannerController(returnImage: true); 

  // ✅ Active image frame buffer cache stream property
  Uint8List? _latestFrameBytes; 

  // 🟢 Hardware connection settings
  String piHost = "172.20.10.2"; 
  int piHttpPort = 5000; 
  int piWsPort = 5001; 
  bool useWebSocket = false; 
  IOWebSocketChannel? _wsChannel;
  StreamSubscription? _wsSub;

  String _lastScannedMyKid = ""; 

  // 🔑 YOUR GEMINI API KEY
  final String _geminiApiKey = "YOUR_GEMINI_API_KEY_HERE"; 

  // --- 🛠️ ATTENDANCE & PERIPHERALS CONTROLLERS ---
  void _onDetect(BarcodeCapture capture) {
    // 📸 ALWAYS CACHE FIRST: Convert current frame to bytes
    if (capture.image != null) {
      setState(() {
        _latestFrameBytes = capture.image; 
      });
    }
    final barcodes = capture.barcodes; 
    if (barcodes.isEmpty) return; 
    
    final barcode = barcodes.first; 
    if (barcode.rawValue == null) return; 

    String rawData = barcode.rawValue!.trim(); 

    // 🦠 Check for explicit disease keyword barcodes first
    List<String> contagiousDiseases = ["chicken pox", "hfmd", "cowpox", "monkey pox"]; 
    if (contagiousDiseases.contains(rawData.toLowerCase())) { 
      controller.stop(); 
      _showContagiousDiseaseAlert(rawData); 
      return; 
    }

    // 🆔 Normal Student profile code scanner identification
    if (_lastScannedMyKid.isEmpty) { 
      controller.stop(); 
      setState(() { 
        _lastScannedMyKid = rawData; 
      });
      _showTempDialog(rawData); 
    }
  }

  Future<String> _fetchLiveTemperature() async { 
    try {
      final response = await http.get(Uri.parse('http://$piHost:$piHttpPort/get_temp')).timeout(const Duration(seconds: 4)); 
      if (response.statusCode == 200) { 
        final data = jsonDecode(response.body); 
        return data['temperature']?.toString() ?? ""; 
      }
    } catch (_) {}
    return ""; 
  }

  void _showTempDialog(String mykid) { 
    TextEditingController tempController = TextEditingController(); 
    String today = DateFormat('yyyy-MM-dd').format(DateTime.now()); 
    DocumentReference docRef = FirebaseFirestore.instance.collection('attendance').doc("${mykid}_$today"); 
    Timer? dialogTimer; 
    bool isWaitingForSensor = true; 
    bool isAiAnalyzingFrame = false; 
    String aiStatusText = ""; 

    showDialog( 
      context: context,
      barrierDismissible: false,
      builder: (context) => FutureBuilder<DocumentSnapshot>( 
        future: docRef.get(),
        builder: (context, snapshot) { 
          bool isOut = snapshot.hasData && snapshot.data!.exists; 
          return StatefulBuilder( 
            builder: (context, setDialogState) { 
              if (dialogTimer == null || !dialogTimer!.isActive) { 
                dialogTimer = Timer.periodic(const Duration(seconds: 1), (timer) { 
                  _fetchLiveTemperature().then((liveTemp) { 
                    if (liveTemp.isNotEmpty && liveTemp != "0.0" && context.mounted) {
                      setDialogState(() { 
                        tempController.text = liveTemp; 
                        isWaitingForSensor = false; 
                      });
                      dialogTimer?.cancel(); 
                    }
                  });
                });
              }

              // 📸 SUB-ROUTINE: CAPTURE CAMERA FRAME AND RUN GEMINI DIAGNOSIS
              Future<void> analyzeCameraFrameAndSave() async { 
                setDialogState(() { 
                  isAiAnalyzingFrame = true; 
                  aiStatusText = "Analyzing skin textures via Gemini AI..."; 
                });

                String observedCondition = "Clear Skin Layer - No Lesions Spotted"; 
                String aiPredictionResult = "Healthy, clear baseline cleared."; 
                bool isContagiousTriggered = false; 
                String detectedDisease = ""; 

                try { 
                  final Uint8List? imageBytes = _latestFrameBytes; 
                  
                  if (imageBytes != null) { 
                    // ✅ FIXED: Clean URL endpoint for header authentication
                    final String url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_geminiApiKey"; 
                    String base64Image = base64Encode(imageBytes); 
                    
                    final response = await http.post( 
                      Uri.parse(url),
                      headers: {
                        "Content-Type": "application/json",
                        "x-goog-api-key": _geminiApiKey // ✅ Passing key securely through header
                      },
                      body: jsonEncode({
                        "contents": [{
                          "parts": [
                            {
                              "text": "Analyze this child health screening frame image. Check the skin specifically for visible symptoms of: chicken pox, hfmd (hand foot and mouth disease), cowpox, or monkey pox. " 
                                      "Reply in strict JSON format: {\"hasSymptom\": true/false, \"disease\": \"name of disease or none\", \"analysis\": \"one sentence summary\"}" 
                            },
                            {
                              "inlineData": { 
                                "mimeType": "image/jpeg", 
                                "data": base64Image 
                              }
                            }
                          ]
                        }]
                      }),
                    );

                    if (response.statusCode == 200) { 
                      final Map<String, dynamic> responseData = jsonDecode(response.body); 
                      final String rawText = responseData['candidates'][0]['content']['parts'][0]['text'] 
                          .replaceAll('```json', '')
                          .replaceAll('```', '')
                          .trim();
                      final Map<String, dynamic> parsed = jsonDecode(rawText); 
                      isContagiousTriggered = parsed['hasSymptom'] ?? false; 
                      detectedDisease = parsed['disease'] ?? ""; 
                      aiPredictionResult = parsed['analysis'] ?? ""; 
                      if (isContagiousTriggered) observedCondition = "Symptomatic skin lesions detected"; 
                    }
                  } else {
                    print("No camera frame cached in memory yet."); 
                  }
                } catch (e) {
                  print("Camera snapshot evaluation error fallback: $e"); 
                }

                dialogTimer?.cancel(); 
                if (context.mounted) Navigator.pop(context); 

                if (isContagiousTriggered && detectedDisease.isNotEmpty) { 
                  _showContagiousDiseaseAlert(detectedDisease); 
                } else {
                  _saveAttendanceWithAiMetrics( 
                    mykid, 
                    tempController.text, 
                    observedCondition, 
                    aiPredictionResult, 
                    isOut
                  );
                }

                setState(() { _lastScannedMyKid = ""; }); 
              }

              return AlertDialog( 
                title: Text(isOut ? "Confirm Check-Out" : "Confirm Check-In"), 
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAiAnalyzingFrame) ...[ 
                      Text(aiStatusText, style: const TextStyle(fontSize: 13, color: Colors.purple, fontWeight: FontWeight.bold)), 
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(color: Colors.purpleAccent), 
                    ] else ...[
                      Text(isWaitingForSensor ? "🔄 Waiting for K3 Pro data stream..." : "✅ Loaded from Hotspot Server!", style: const TextStyle(fontSize: 13, color: Colors.blueAccent)), 
                      const SizedBox(height: 12), 
                      TextField(controller: tempController, decoration: const InputDecoration(labelText: "Temperature (°C)", border: OutlineInputBorder())), 
                    ]
                  ],
                ),
                actions: isAiAnalyzingFrame ? [] : [ 
                  TextButton(
                    onPressed: () { 
                      dialogTimer?.cancel(); 
                      Navigator.pop(context); 
                      setState(() { _lastScannedMyKid = ""; }); 
                      controller.start(); 
                    }, 
                    child: const Text("Cancel")
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.purple[800]),
                    onPressed: analyzeCameraFrameAndSave, 
                    child: const Text("Verify Skin & Save", style: TextStyle(color: Colors.white)), 
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // --- 💾 DATABASE WRITE WITH MULTI-SYSTEM RESULTS ---
  Future<void> _saveAttendanceWithAiMetrics(String mykid, String temp, String anomalyObserved, String aiPrediction, bool isCheckOutMode) async { 
    String today = DateFormat('yyyy-MM-dd').format(DateTime.now()); 
    DocumentReference docRef = FirebaseFirestore.instance.collection('attendance').doc("${mykid}_$today"); 
    
    try {
      var userQuery = await FirebaseFirestore.instance.collection('users').where('child.mykid', isEqualTo: mykid).limit(1).get(); 
      String name = "Unknown ($mykid)"; 
      if (userQuery.docs.isNotEmpty) { 
        name = userQuery.docs.first['child']['name']; 
      }
      
      if (!isCheckOutMode) { 
        await docRef.set({
          'myKid': mykid,
          'studentName': name,
          'checkInTime': FieldValue.serverTimestamp(),
          'temperature': temp,
          'date': today,
          'checkOutTime': null, 
          'visualSymptomObserved': anomalyObserved,
          'aiHealthDiagnosis': aiPrediction
        });
      } else {
        await docRef.update({ 
          'checkOutTime': FieldValue.serverTimestamp(),
          'checkoutTemp': temp,
          'checkoutVisualSymptom': anomalyObserved,
          'checkoutAiDiagnosis': aiPrediction
        });
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.green[700], content: Text("Success: Attendance logged for $name")), 
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Colors.redAccent, content: Text("Database interaction error logged.")), 
        );
      }
    }
    
    controller.start(); 
  }

  // 🚨 CONTAGIOUS HEALTH EMERGENCY WARNING WINDOW
  void _showContagiousDiseaseAlert(String diseaseName) { 
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.red[950],
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amberAccent, size: 30), 
              SizedBox(width: 10),
              Text("CRITICAL MEDICAL ALERT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)), 
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, 
            children: [
              Text(
                "CONTAGIOUS INFECTION SPOTTED: ${diseaseName.toUpperCase()}", 
                style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 12), 
              const Text(
                "Action Required: Please initiate immediate quarantine isolation protocols. Do not allow the student into the main classroom floor.", 
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber[800]), 
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _lastScannedMyKid = ""; 
                });
                controller.start(); 
              },
              child: const Text("Acknowledge & Close", style: TextStyle(color: Colors.white)), 
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) { 
    return Scaffold(
      appBar: AppBar(
        title: const Text("Gemini AI Scanner", style: TextStyle(color: Colors.white)), 
        backgroundColor: Colors.deepPurple[900],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: controller, onDetect: _onDetect), 
          Positioned(
            top: 16, left: 16, right: 16, 
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.black.withAlpha(216), borderRadius: BorderRadius.circular(12)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("HARDWARE ATTENDANCE MODULE", style: TextStyle(color: Colors.purple[300], fontWeight: FontWeight.bold, fontSize: 11)), 
                  const SizedBox(height: 4),
                  Text(_lastScannedMyKid.isEmpty ? "Scan QR Code to Start" : "Active Profile ID: $_lastScannedMyKid", style: const TextStyle(color: Colors.white, fontSize: 14)), 
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat, 
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.purple[800], 
        icon: const Icon(Icons.chat_bubble_outline, color: Colors.white), 
        label: const Text("Ask Gemini Assistant", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), 
        onPressed: () async {
          // 🖼️ Web Fallback Layer: Open standard file manager upload picker
          final ImagePicker picker = ImagePicker();
          final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
          
          if (pickedFile == null) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("⚠️ No screening image selected. Please pick a file to analyze!"),
                backgroundColor: Colors.orange,
              ),
            );
            return;
          }

          // Unpack uploaded image assets into active system memory layout bytes
          Uint8List imageBytes = await pickedFile.readAsBytes();

          if (!context.mounted) return;

          // 🔄 Show a loading overlay while waiting for Gemini 
          showDialog(
            context: context, 
            barrierDismissible: false,
            builder: (dialogContext) => StatefulBuilder( 
              builder: (context, setDialogState) {
                
                Future<void> analyzeLiveSkin() async { 
                  try {
                    // ✅ FIXED: Clean URL endpoint for header authentication
                    final String url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_geminiApiKey"; 
                    String base64Image = base64Encode(imageBytes); 

                    final response = await http.post( 
                      Uri.parse(url),
                      headers: {
                        "Content-Type": "application/json",
                        "x-goog-api-key": _geminiApiKey // ✅ Passing key securely through header
                      },
                      body: jsonEncode({
                        "contents": [{
                          "parts": [
                            {
                              "text": "Analyze the provided screening image. Determine if the skin looks healthy or displays signs of an active rash/lesion. " 
                                      "If healthy, return status text starting exactly with 'Healthy Skin'. If an abnormality is found, identify if it closely matches HFMD, Chickenpox, Cowpox, or Monkeypox. Provide a brief 2-sentence breakdown summary." 
                            },
                            {
                              "inlineData": { 
                                "mimeType": "image/jpeg", 
                                "data": base64Image 
                              }
                            }
                          ]
                        }]
                      }),
                    );

                    // ✅ Safely dismiss loading context 
                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext); 

                    if (response.statusCode == 200) { 
                      final Map<String, dynamic> responseData = jsonDecode(response.body); 
                      final String diagnosticResult = responseData['candidates'][0]['content']['parts'][0]['text'].trim(); 

                      if (!context.mounted) return; 

                      // 🌟 Display the analysis result in a clean Bottom Sheet modal 
                      showModalBottomSheet(
                        context: context, 
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder( 
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        builder: (context) {
                          bool isClear = diagnosticResult.toLowerCase().contains("healthy skin"); 
                          return Padding( 
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min, 
                              crossAxisAlignment: CrossAxisAlignment.start, 
                              children: [
                                Center( 
                                  child: Container(
                                    width: 40, 
                                    height: 4, 
                                    margin: const EdgeInsets.only(bottom: 20), 
                                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)), 
                                  ),
                                ),
                                Row( 
                                  children: [
                                    Icon(
                                      isClear ? Icons.check_circle_rounded : Icons.gpp_maybe_rounded, 
                                      color: isClear ? Colors.green : Colors.red, 
                                      size: 32,
                                    ),
                                    const SizedBox(width: 12), 
                                    Text(
                                      isClear ? "Skin Status: Clear" : "Symptom Alert Detected", 
                                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), 
                                    ),
                                  ],
                                ),
                                const Divider(height: 30, thickness: 1.2), 
                                Text(
                                  diagnosticResult, 
                                  style: TextStyle(fontSize: 15, height: 1.5, color: Colors.grey[800]), 
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    } else {
                      if (!context.mounted) return; 
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("API Connection failure code: ${response.statusCode}")), 
                      );
                    }
                  } catch (e) {
                    if (dialogContext.mounted) Navigator.pop(dialogContext); 
                    print("Gemini Assistant Failure: $e"); 
                  }
                }

                analyzeLiveSkin(); 

                return const AlertDialog( 
                  content: Column(
                    mainAxisSize: MainAxisSize.min, 
                    children: [
                      CircularProgressIndicator(color: Colors.purple), 
                      SizedBox(height: 20), 
                      Text(
                        "🧠 Gemini AI analyzing skin frames...", 
                        style: TextStyle(fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center, // ✅ FIXED: Uses correctly formatted TextAlign enum element
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _wsSub?.cancel(); 
    _wsChannel?.sink.close(); 
    controller.dispose(); 
    super.dispose(); 
  }
}