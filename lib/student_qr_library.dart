//import 'admin_features.dart';

import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:qr_flutter/qr_flutter.dart';



class StudentQrLibrary extends StatefulWidget {

  const StudentQrLibrary({super.key});



  @override

  State<StudentQrLibrary> createState() => _StudentQrLibraryState();

}



class _StudentQrLibraryState extends State<StudentQrLibrary> {

  String _searchQuery = "";



  // This function creates the "Parent-style" Large QR View

  void _showQRDialog(String name, String mykid) {

    showDialog(

      context: context,

      builder: (context) => AlertDialog(

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        content: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            Text(

              name.toUpperCase(),

              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),

            ),

            const SizedBox(height: 10),

            Text("MyKid: $mykid", style: const TextStyle(color: Colors.grey)),

            const SizedBox(height: 20),

            // The Large QR Code

            Container(

              padding: const EdgeInsets.all(10),

              decoration: BoxDecoration(

                color: Colors.white,

                border: Border.all(color: Colors.orange.shade900, width: 2),

                borderRadius: BorderRadius.circular(15),

              ),

              child: QrImageView(

                data: mykid,

                version: QrVersions.auto,

                size: 250.0, // Large size like parent's page

              ),

            ),

            const SizedBox(height: 20),

            ElevatedButton(

              style: ElevatedButton.styleFrom(

                backgroundColor: Colors.orange[900],

                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),

              ),

              onPressed: () => Navigator.pop(context),

              child: const Text("Close", style: TextStyle(color: Colors.white)),

            ),

          ],

        ),

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(

        title: const Text("Student QR Library"),

        backgroundColor: Colors.orange[900],

      ),

      body: Column(

        children: [

          Padding(

            padding: const EdgeInsets.all(12.0),

            child: TextField(

              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),

              decoration: InputDecoration(

                hintText: "Search student...",

                prefixIcon: const Icon(Icons.search),

                filled: true,

                fillColor: Colors.grey[200],

                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),

              ),

            ),

          ),

          Expanded(

            child: StreamBuilder<QuerySnapshot>(

              stream: FirebaseFirestore.instance

                  .collection('users')

                  .where('role', isEqualTo: 'Parent')

                  .snapshots(),

              builder: (context, snapshot) {

                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());



                final docs = snapshot.data!.docs.where((doc) {

                  var data = doc.data() as Map<String, dynamic>;

                  String name = (data['child']?['name'] ?? "").toString().toLowerCase();

                  return name.contains(_searchQuery);

                }).toList();



                return GridView.builder(

                  padding: const EdgeInsets.all(15),

                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(

                    crossAxisCount: 2, // Shows two students per row

                    childAspectRatio: 0.8,

                    crossAxisSpacing: 10,

                    mainAxisSpacing: 10,

                  ),

                  itemCount: docs.length,

                  itemBuilder: (context, index) {

                    var data = docs[index].data() as Map<String, dynamic>;

                    String name = data['child']?['name'] ?? "Unknown";

                    String mykid = data['child']?['mykid'] ?? "N/A";



                    return InkWell(

                      onTap: () => _showQRDialog(name, mykid), // CLICK TO SEE LARGE QR

                      child: Card(

                        elevation: 3,

                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),

                        child: Column(

                          mainAxisAlignment: MainAxisAlignment.center,

                          children: [

                            QrImageView(data: mykid, size: 100), // Small preview

                            const SizedBox(height: 10),

                            Padding(

                              padding: const EdgeInsets.symmetric(horizontal: 8.0),

                              child: Text(

                                name.toUpperCase(),

                                textAlign: TextAlign.center,

                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),

                                maxLines: 1,

                                overflow: TextOverflow.ellipsis,

                              ),

                            ),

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