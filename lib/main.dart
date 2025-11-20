import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'views/auth/register_view.dart';
import 'package:flexa_app_nizi/views/home/serviceprov_homepage_view.dart';
import 'package:flexa_app_nizi/views/home/service_provider_profile_view.dart';
import 'package:flexa_app_nizi/views/home/sp_revenue_view.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();  // Initialize Firebase
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FLEXA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: ThemeData.light().textTheme.apply(fontFamily: 'Poppins'),
        scaffoldBackgroundColor: Color(0xFFfcfaf5),
        primaryColor: Color(0xFF1A2E45),
        splashFactory: NoSplash.splashFactory,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF1A2E45),
            foregroundColor: Color(0xFFfcfaf5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFfcfaf5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Color(0xFF1A2E45), width: 1.5),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          labelStyle: TextStyle(color: Colors.grey[800]),
        ),
      ),


      home: RegisterView(), // 👈 or LoginView

      routes: {
        '/spDashboard': (context) => ServiceProvHomePage(),
        '/spProfile': (context) => ServiceProviderProfileView(),
        '/spRevenue': (context) => SPRevenueView(),
      },
    );
  }
}
