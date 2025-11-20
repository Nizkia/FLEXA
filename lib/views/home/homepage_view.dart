import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../viewmodels/home_viewmodel.dart';
import '../../views/home/service_detail_view.dart';
import '../../views/home/customer_profile_view.dart';
import '../../views/home/cust_service_history_view.dart';
import '../../views/home/customer_lastreviews_view.dart';
import '../auth/login_view.dart';
import '../../models/service_model.dart';



class HomePageView extends StatefulWidget {
  @override
  _HomePageViewState createState() => _HomePageViewState();
}

class _HomePageViewState extends State<HomePageView> {
  final headlineStyle = TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Poppins', color: Color(0xFF1b3a54));
  final bodyStyle = TextStyle(fontSize: 16, fontFamily: 'Poppins', color: Colors.black87);
  final TextEditingController _feedbackController = TextEditingController();
  // FLEXA brand helpers
  final Color kFlexaNavy = const Color(0xFF1b3a54);
  final Color kFlexaCream = const Color(0xFFfcfaf5);

// Pick an icon based on category
  IconData _iconForCategory(String name) {
    final n = name.toLowerCase();
    if (n.contains('beauty') || n.contains('brow') || n.contains('hair')) return Icons.brush_rounded;
    if (n.contains('education') || n.contains('tutor')) return Icons.menu_book_rounded;
    if (n.contains('tech') || n.contains('repair')) return Icons.memory_rounded;
    if (n.contains('house') || n.contains('clean') || n.contains('chores')) return Icons.home_rounded;
    if (n.contains('transport') || n.contains('delivery')) return Icons.delivery_dining_rounded;
    return Icons.widgets_rounded;
  }

// Accent color per category (used for the left stripe)
  Color _colorForCategory(String name) {
    final n = name.toLowerCase();
    if (n.contains('beauty')) return const Color(0xFFffd6e7);
    if (n.contains('education')) return const Color(0xFFd6ecff);
    if (n.contains('tech')) return const Color(0xFFdff9fb);
    if (n.contains('house')) return const Color(0xFFe9f5db);
    if (n.contains('transport')) return const Color(0xFFfff3cd);
    return Colors.grey.shade200;
  }

// Single card widget for a service
  // Use the real type so we catch mistakes at compile time
  Widget _buildServiceCard(ServiceItem service) {
    final category = service.categoryName;
    final provider = service.providerName;
    final serviceName = service.serviceName;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ServiceDetailView(
              serviceId: service.serviceId,
              userIdSP: service.userIdSP,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // category accent stripe
            Container(
              width: 6,
              height: 96,
              decoration: BoxDecoration(
                color: _colorForCategory(category),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),

            // icon avatar (no imageUrl needed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: CircleAvatar(
                radius: 28,
                backgroundColor: kFlexaCream,
                child: Icon(_iconForCategory(category), color: kFlexaNavy),
              ),
            ),

            // text
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // highlight service name
                    Text(
                      serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // category chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _colorForCategory(category),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_iconForCategory(category), size: 14, color: kFlexaNavy),
                          const SizedBox(width: 6),
                          Text(
                            category,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: kFlexaNavy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),

                    // provider
                    Text(
                      'by $provider',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.chevron_right, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }




  String _searchQuery = '';
  String _selectedSort = 'A-Z';

  Future<void> _submitFeedback() async {
    final user = FirebaseAuth.instance.currentUser;
    final feedbackText = _feedbackController.text.trim();

    if (user == null || feedbackText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please log in and enter your feedback.")));
      return;
    }

    try {
      // Fetch the current feedback counter
      final counterRef = FirebaseFirestore.instance.collection('counters').doc('feedback_counter');
      final counterSnap = await counterRef.get();
      int current = (counterSnap.data()?['current'] ?? 0) + 1;
      final feedbackID = 'FB${current.toString().padLeft(4, '0')}';

      // Store feedback
      await FirebaseFirestore.instance.collection('feedbacks').doc(feedbackID).set({
        'FeedbackID': feedbackID,
        'Comment': feedbackText,
        'Date': Timestamp.now(),
        'Status': 'Unread',
        'UserID': user.uid,
      });

      // Update counter
      await counterRef.set({'current': current});

      _feedbackController.clear();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("✅ Feedback submitted. Thank you!")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("❌ Failed to submit feedback: $e")));
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFDFBF9),
      appBar: AppBar(
        title: Text('FLEXA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, fontFamily: 'Poppins', color: Colors.white)),
        backgroundColor: Color(0xFF092C49),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      drawer: Drawer(
        child: Container(
          color: Color(0xFFfcfaf5),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser?.uid)
                    .get(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return UserAccountsDrawerHeader(
                      decoration: BoxDecoration(color: Color(0xFF1b3a54)),
                      accountName: Text("Loading...", style: TextStyle(fontFamily: 'Poppins')),
                      accountEmail: Text("...", style: TextStyle(fontFamily: 'Poppins')),
                      currentAccountPicture: CircleAvatar(
                        backgroundImage: AssetImage('assets/dummy_profile.png'),
                      ),
                    );
                  }

                  final userData = snapshot.data!.data() as Map<String, dynamic>;

                  return UserAccountsDrawerHeader(
                    decoration: BoxDecoration(color: Color(0xFF1b3a54)),
                    accountName: Text(userData['UName'] ?? 'No Name', style: TextStyle(fontFamily: 'Poppins')),
                    accountEmail: Text(userData['UserID'] ?? '', style: TextStyle(fontFamily: 'Poppins')),
                    currentAccountPicture: CircleAvatar(
                      backgroundImage: AssetImage('assets/dummy_profile.png'),
                    ),
                  );
                },
              ),

              ListTile(
                leading: Icon(Icons.person),
                title: Text('View Profile', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CustomerProfileView()),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.history),
                title: Text('Services History', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CustServiceHistoryView()),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.reviews),
                title: Text('My Reviews', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CustomerLastReviewsView()),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.home),
                title: Text('Back to Homepage', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: Icon(Icons.logout),
                title: Text('Logout', style: TextStyle(fontFamily: 'Poppins')),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => LoginView()), // or RoleSelectorView if needed
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
      body: Consumer<HomeViewModel>(
        builder: (context, vm, _) {
          List<ServiceItem> services = vm.services.cast<ServiceItem>();
          //var services = vm.services;

          if (_searchQuery.isNotEmpty) {
            services = services.where((s) =>
            s.serviceName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                s.categoryName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                s.providerName.toLowerCase().contains(_searchQuery.toLowerCase())
            ).toList();
          }

          if (_selectedSort == 'A-Z') {
            services.sort((a, b) => a.serviceName.compareTo(b.serviceName));
          } else if (_selectedSort == 'Z-A') {
            services.sort((a, b) => b.serviceName.compareTo(a.serviceName));
          } else if (_selectedSort == 'Category') {
            services.sort((a, b) => a.categoryName.compareTo(b.categoryName));
          }

          return ListView(
            padding: EdgeInsets.all(16),
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search by service, provider, or category...',
                  prefixIcon: Icon(Icons.search, color: kFlexaNavy),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: kFlexaNavy, width: 1.5),
                  ),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),

              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Sort by:', style: bodyStyle),
                  DropdownButton<String>(
                    value: _selectedSort,
                    items: ['A-Z', 'Z-A', 'Category'].map((sort) {
                      return DropdownMenuItem(
                        value: sort,
                        child: Text(sort, style: TextStyle(fontFamily: 'Poppins')),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedSort = val!),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Text('Explore by Category', style: headlineStyle),
              SizedBox(height: 10),

              if (services.isEmpty)
                Text("No services available yet.", style: bodyStyle)
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    //Text('Top Service Providers', style: headlineStyle),
                    //Icon(Icons.star, color: Color(0xFF1b3a54)),
                  ],
                ),
                SizedBox(height: 10),
                ...services.map(_buildServiceCard).toList(),

              ],

              // Divider(height: 40),
              //
              // Text('Didn’t see a service you wish for?', style: headlineStyle),
              // SizedBox(height: 8),
              // Text('Propose one today 👇', style: bodyStyle),
              // SizedBox(height: 10),
              //
              // ProposalForm(),
              Divider(height: 32, thickness: 1),
              Text("Leave Feedback", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              TextField(
                controller: _feedbackController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Write your feedback here...',
                  prefixIcon: Icon(Icons.feedback),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              SizedBox(height: 8),
              Center(
                child: ElevatedButton(
                  onPressed: _submitFeedback,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF1b3a54),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text("Submit Feedback", style: TextStyle(fontFamily: 'Poppins')),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ProposalForm extends StatefulWidget {
  @override
  _ProposalFormState createState() => _ProposalFormState();
}

class _ProposalFormState extends State<ProposalForm> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              hintText: 'Proposed Title',
              prefixIcon: Icon(Icons.title),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          SizedBox(height: 8),
          TextField(
            controller: _descController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Description',
              prefixIcon: Icon(Icons.description),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          SizedBox(height: 12),
          Center(
            child: ElevatedButton(
              onPressed: () {
                final title = _titleController.text;
                final desc = _descController.text;

                if (title.isNotEmpty && desc.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text("Proposal submitted: $title"),
                  ));
                  _titleController.clear();
                  _descController.clear();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1b3a54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text("Submit Proposal", style: TextStyle(fontFamily: 'Poppins')),
            ),

          )

        ],


      ),
    );
  }
}
