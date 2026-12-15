// 1. IMPORTS
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  String _selectedRole = 'Parent';

  // --- 1. TEACHER CONTROLLERS ---
  final _tName = TextEditingController(), 
        _tIC = TextEditingController(), 
        _tPhone = TextEditingController(), 
        _tEmail = TextEditingController(), 
        _tPass = TextEditingController();

  // --- 2. CHILD CONTROLLERS ---
  final _cMyKid = TextEditingController(), 
        _cName = TextEditingController(), 
        _cDOB = TextEditingController(), 
        _cRace = TextEditingController(), 
        _cReligion = TextEditingController(), 
        _cNationality = TextEditingController();
  String _selectedGender = "Male";

  // --- 3. FATHER CONTROLLERS ---
  final _fName = TextEditingController(), 
        _fIC = TextEditingController(), 
        _fNationality = TextEditingController(), 
        _fOccupation = TextEditingController(), 
        _fPhone = TextEditingController(), 
        _fEmail = TextEditingController(), 
        _fPass = TextEditingController();

  // --- 4. MOTHER CONTROLLERS ---
  final _mName = TextEditingController(), 
        _mIC = TextEditingController(), 
        _mNationality = TextEditingController(), 
        _mOccupation = TextEditingController(), 
        _mPhone = TextEditingController(), 
        _mEmail = TextEditingController(), 
        _mPass = TextEditingController();

  // Helper to show errors
  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red)
    );
  }

  // --- REGISTRATION LOGIC ---
  Future<void> _handleRegistration() async {
    // 1. DOMAIN VALIDATION
    if (_selectedRole == 'Parent') {
      if (!_fEmail.text.trim().endsWith('@aulid.com') || !_mEmail.text.trim().endsWith('@aulid.com')) {
        _showError("Both Parent emails must end with @aulid.com");
        return;
      }
    } else {
      if (!_tEmail.text.trim().endsWith('@staffaulid.com')) {
        _showError("Teacher email must end with @staffaulid.com");
        return;
      }
    }

    // Show Loading
    showDialog(
      context: context, 
      barrierDismissible: false, 
      builder: (context) => const Center(child: CircularProgressIndicator(color: Color(0xFFE65100)))
    );

    try {
      String mainUid = "";
      String? motherUid;

      if (_selectedRole == 'Parent') {
        // Create Father (Primary Auth)
        UserCredential fCred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _fEmail.text.trim(), 
          password: _fPass.text.trim(),
        );
        mainUid = fCred.user!.uid;

        // Create Mother (Secondary App initialization)
        FirebaseApp tempApp;
        try {
          tempApp = await Firebase.initializeApp(name: 'TempMum', options: Firebase.app().options);
        } catch (e) {
          tempApp = Firebase.app('TempMum');
        }
        
        UserCredential mCred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
          email: _mEmail.text.trim(), 
          password: _mPass.text.trim(),
        );
        motherUid = mCred.user!.uid;
        await tempApp.delete(); 
      } else {
        // Create Teacher
        UserCredential tCred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _tEmail.text.trim(), 
          password: _tPass.text.trim(),
        );
        mainUid = tCred.user!.uid;
      }

      // 2. PREPARE DATA FOR FIRESTORE (Updated with password fields)
      Map<String, dynamic> userData = {
        'uid': mainUid,
        'role': _selectedRole,
        'registrationDate': FieldValue.serverTimestamp(),
      };

      if (_selectedRole == 'Parent') {
        userData.addAll({
          'child': {
            'name': _cName.text, 
            'mykid': _cMyKid.text, 
            'dob': _cDOB.text, 
            'gender': _selectedGender, 
            'race': _cRace.text, 
            'religion': _cReligion.text, 
            'nationality': _cNationality.text
          },
          'father': {
            'uid': mainUid, 
            'name': _fName.text, 
            'email': _fEmail.text.trim(), 
            'password': _fPass.text.trim(), // <--- SAVES PASSWORD TO FIRESTORE
            'ic': _fIC.text, 
            'nationality': _fNationality.text, 
            'occupation': _fOccupation.text, 
            'phone': _fPhone.text
          },
          'mother': {
            'uid': motherUid, 
            'name': _mName.text, 
            'email': _mEmail.text.trim(), 
            'password': _mPass.text.trim(), // <--- SAVES PASSWORD TO FIRESTORE
            'ic': _mIC.text, 
            'nationality': _mNationality.text, 
            'occupation': _mOccupation.text, 
            'phone': _mPhone.text
          },
        });
      } else {
        userData.addAll({
          'teacher': {
            'name': _tName.text, 
            'ic': _tIC.text, 
            'phone': _tPhone.text, 
            'email': _tEmail.text.trim(),
            'password': _tPass.text.trim(), // <--- SAVES PASSWORD TO FIRESTORE
          }
        });
      }

      // 3. SAVE TO FIRESTORE
      await FirebaseFirestore.instance.collection('users').doc(mainUid).set(userData);
      
      if (!mounted) return;
      Navigator.pop(context); // Close loading
      _showSuccessDialog();
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading
      _showError(e.toString());
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context, 
      builder: (context) => AlertDialog(
        title: const Text("Success"), 
        content: const Text("Registration complete!"),
        actions: [
          TextButton(
            onPressed: () { 
              Navigator.pop(context); 
              Navigator.pop(context); 
            }, 
            child: const Text("OK")
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Registration'), 
        backgroundColor: const Color(0xFFE65100), 
        foregroundColor: Colors.white
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Parent', label: Text('Parent'), icon: Icon(Icons.family_restroom)),
                ButtonSegment(value: 'Teacher', label: Text('Teacher'), icon: Icon(Icons.school)),
              ],
              selected: {_selectedRole},
              onSelectionChanged: (newVal) => setState(() => _selectedRole = newVal.first),
            ),
            const SizedBox(height: 20),
            _selectedRole == 'Parent' ? _buildParentForm() : _buildTeacherForm(),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _handleRegistration,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50), 
                backgroundColor: const Color(0xFFE65100)
              ),
              child: const Text("SUBMIT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherForm() {
    return Column(children: [
      _sectionHeader("Teacher Details"),
      _customTextField("Full Name", Icons.person, _tName),
      _customTextField("IC Number", Icons.badge, _tIC),
      _customTextField("Phone", Icons.phone, _tPhone),
      _customTextField("Email (@staffaulid.com)", Icons.email, _tEmail),
      _customTextField("Password", Icons.lock, _tPass, obscure: true),
    ]);
  }

  Widget _buildParentForm() {
    return Column(children: [
      _sectionHeader("1. Child's Info"),
      _customTextField("Child Name", Icons.child_care, _cName),
      _customTextField("MyKid Number", Icons.fingerprint, _cMyKid),
      _customTextField("Date of Birth", Icons.calendar_today, _cDOB, hint: "DD/MM/YYYY"),
      _customDropdown("Gender", ["Male", "Female"], (val) => setState(() => _selectedGender = val!)),
      _customTextField("Race", Icons.people, _cRace),
      _customTextField("Religion", Icons.mosque, _cReligion),
      _customTextField("Nationality", Icons.flag, _cNationality),

      _sectionHeader("2. Father's Info"),
      _customTextField("Father Name", Icons.person, _fName),
      _customTextField("IC Number", Icons.badge, _fIC),
      _customTextField("Occupation", Icons.work, _fOccupation),
      _customTextField("Phone", Icons.phone, _fPhone),
      _customTextField("Email (@aulid.com)", Icons.email, _fEmail),
      _customTextField("Password", Icons.lock, _fPass, obscure: true),

      _sectionHeader("3. Mother's Info"),
      _customTextField("Mother Name", Icons.person, _mName),
      _customTextField("IC Number", Icons.badge, _mIC),
      _customTextField("Occupation", Icons.work, _mOccupation),
      _customTextField("Phone", Icons.phone, _mPhone),
      _customTextField("Email (@aulid.com)", Icons.email, _mEmail),
      _customTextField("Password", Icons.lock, _mPass, obscure: true),
    ]);
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, 
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFE65100))),
          const Divider(thickness: 1.5),
        ]
      ),
    );
  }

  Widget _customTextField(String l, IconData i, TextEditingController c, {bool obscure = false, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12), 
      child: TextField(
        controller: c, 
        obscureText: obscure, 
        decoration: InputDecoration(
          labelText: l, 
          hintText: hint, 
          prefixIcon: Icon(i, color: const Color(0xFFE65100)), 
          border: const OutlineInputBorder()
        )
      )
    );
  }

  Widget _customDropdown(String label, List<String> items, Function(String?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        initialValue: items.first,
        decoration: InputDecoration(
          labelText: label, 
          border: const OutlineInputBorder(), 
          prefixIcon: const Icon(Icons.wc, color: Color(0xFFE65100))
        ),
        items: items.map((val) => DropdownMenuItem(value: val, child: Text(val))).toList(),
        onChanged: onChanged,
      ),
    );
  }
}