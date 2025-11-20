import 'package:flutter/material.dart';
import '../home/homepage_view.dart';
import '../home/serviceprov_homepage_view.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/home_viewmodel.dart';

class RoleSelectorView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Select Your Role')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChangeNotifierProvider(
                      create: (_) => HomeViewModel()..fetchServices(),
                      child: HomePageView(),
                    ),
                  ),
                );
              },
              child: Text('Continue as Customer'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => ServiceProvHomePage()),
                );
              },
              child: Text('Continue as Service Provider'),
            ),
          ],
        ),
      ),
    );
  }
}
