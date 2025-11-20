import 'package:flutter/material.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../models/user_model.dart';
import 'login_view.dart';

class RegisterView extends StatefulWidget {
  @override
  _RegisterViewState createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _authVM = AuthViewModel();
  final _formKey = GlobalKey<FormState>();
  String name = '', email = '', password = '', address = '', phone = '', loc = '';
  List<String> selectedRoles = [];

  final primaryColor = const Color(0xFF1A2E45); // FLEXA navy
  final backgroundColor = const Color(0xFFF9FAFB);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 450),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 32),
                    Column(
                      children: [
                        Text(
                          "Create Your FLEXA Account",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryColor),
                        ),
                        //const SizedBox(height: 2),
                        Text(
                          "with just a few easy steps.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: Colors.black54),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildInput("Full Name",
                            onChanged: (v) => name = v,
                            validator: (v) => v == null || v.trim().isEmpty ? 'Full name is required' : null,
                            icon: Icons.person,
                          ),
                          _buildInput("Email",
                            onChanged: (v) => email = v,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return 'Email is required';
                              final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                              if (!emailRegex.hasMatch(v)) return 'Enter a valid email';
                              return null;
                            },
                            icon: Icons.email,
                          ),
                          _buildInput("Password",
                            onChanged: (v) => password = v,
                            obscureText: true,
                            validator: (v) => v == null || v.trim().isEmpty ? 'Password is required' : null,
                            icon: Icons.lock,
                          ),
                          const SizedBox(height: 16),
                          Text("Select Role(s):", style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          _buildRoleChips(),
                          if (selectedRoles.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                "Please select at least one role",
                                style: TextStyle(color: Colors.red[700], fontSize: 12),
                              ),
                            ),
                          _buildInput("Address",
                            onChanged: (v) => address = v,
                            validator: (v) => v == null || v.trim().isEmpty ? 'Address is required' : null,
                            icon: Icons.home,
                          ),
                          _buildInput("Phone No",
                            onChanged: (v) => phone = v,
                            keyboardType: TextInputType.phone,
                            validator: (v) => v == null || v.trim().isEmpty ? 'Phone number is required' : null,
                            icon: Icons.phone,
                          ),
                          _buildInput("Location",
                            onChanged: (v) => loc = v,
                            icon: Icons.location_on,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 2,
                              splashFactory: NoSplash.splashFactory,
                            ),
                            child: const Text("Register", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Already have an account? Log in ",
                                style: TextStyle(
                                  color: Color(0xFF1A2E45),
                                  fontSize: 14,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => LoginView()),
                                  );
                                },
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: Text(
                                    "here",
                                    style: TextStyle(
                                      color: Color(0xFF1A2E45),
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput(String label,
      {bool obscureText = false,
        TextInputType keyboardType = TextInputType.text,
        required Function(String) onChanged,
        String? Function(String?)? validator,
        IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          prefixIcon: icon != null ? Icon(icon, color: primaryColor) : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: primaryColor, width: 1.2),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        obscureText: obscureText,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        validator: validator,
      ),
    );
  }

  Widget _buildRoleChips() {
    final roles = {'customer': 'Customer', 'serviceprov': 'Service Provider'};

    return Wrap(
      spacing: 12,
      children: roles.entries.map((entry) {
        final value = entry.key;
        final label = entry.value;
        final isSelected = selectedRoles.contains(value);

        return ChoiceChip(
          label: Text(label),
          selected: isSelected,
          selectedColor: primaryColor.withOpacity(0.2),
          backgroundColor: Colors.grey[200],
          labelStyle: TextStyle(
            color: isSelected ? primaryColor : Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          onSelected: (selected) {
            setState(() {
              if (selected) {
                selectedRoles.add(value);
              } else {
                selectedRoles.remove(value);
              }
            });
          },
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        );
      }).toList(),
    );
  }

  void _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedRoles.isEmpty) {
      setState(() {}); // refresh role warning
      return;
    }

    final user = UserModel(
      userId: '', // let Firebase Auth assign UID
      name: name,
      email: email,
      role: selectedRoles,
      address: address,
      phone: phone,
      location: loc,
    );

    final error = await _authVM.registerUser(user, password);

    if (error == null) {
      // ✅ Create serviceprov doc if user chose that role
      if (selectedRoles.contains('serviceprov')) {
        final currentUser = await _authVM.getCurrentUser();
        if (currentUser != null) {
          await _authVM.createServiceProvDoc(currentUser.uid);
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Registered successfully')));
      await Future.delayed(const Duration(seconds: 1));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginView()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

}
