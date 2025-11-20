import 'package:google_fonts/google_fonts.dart';// lib/main_admin.dart
import 'package:flutter/material.dart';
import 'views/admin/admin_dashboard.dart';
import 'views/admin/admin_login.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(FlexaAdminApp());
}

class FlexaAdminApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FLEXA Admin Panel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Color(0xFFfcfaf5),
        primaryColor: Color(0xFF1b3a54),
        fontFamily: GoogleFonts.poppins().fontFamily,
      ),
      home: AdminLoginPage(),
    );
  }
}
