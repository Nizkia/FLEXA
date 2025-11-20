import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flexa_app_nizi/views/home/serviceprov_homepage_view.dart';
import 'package:flutter/material.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../home/homepage_view.dart';
import '../auth/role_selector_view.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/home_viewmodel.dart';

class LoginView extends StatefulWidget {
  @override
  _LoginViewState createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _authVM = AuthViewModel();
  final _formKey = GlobalKey<FormState>();
  String email = '';
  String password = '';

  final primaryColor = const Color(0xFF1A2E45); // FLEXA navy

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF9FAFB),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 60),
                  Text(
                    'Welcome Back!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 32),

                  _buildInput("Email", onChanged: (v) => email = v),
                  _buildInput("Password", obscureText: true, onChanged: (v) => password = v),

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 2,
                        splashFactory: NoSplash.splashFactory,
                      ),
                      child: const Text(
                        'Login',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput(String label,
      {bool obscureText = false,
        required Function(String) onChanged}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextFormField(
        obscureText: obscureText,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: primaryColor, width: 1.5),
          ),
        ),
        style: const TextStyle(fontSize: 14),
      ),
    );
  }

  void _handleLogin() async {
    final uid = await _authVM.loginUser(email, password);
    if (uid != null) {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final roles = List<String>.from(userDoc['URole']);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Login successful')));
      await Future.delayed(Duration(seconds: 1));

      if (roles.length == 2) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => RoleSelectorView()));
      } else if (roles.contains('customer')) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChangeNotifierProvider(
              create: (_) => HomeViewModel()..fetchServices(),
              child: HomePageView(),
            ),
          ),
        );
      } else if (roles.contains('serviceprov')) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ServiceProvHomePage()));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Login failed.')));
    }
  }
}
