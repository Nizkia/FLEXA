import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class DisputesView extends StatefulWidget {
  const DisputesView({Key? key}) : super(key: key);

  @override
  _DisputesViewState createState() => _DisputesViewState();
}

class _DisputesViewState extends State<DisputesView> {
  String selectedStatus = 'All';

  void _showRespondDialog(BuildContext context, String feedbackID) {
    final TextEditingController _responseController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Respond to Feedback"),
        content: TextField(
          controller: _responseController,
          maxLines: 3,
          decoration: InputDecoration(hintText: "Enter response..."),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              FirebaseFirestore.instance
                  .collection('feedbacks')
                  .doc(feedbackID)
                  .update({'Response': _responseController.text});
              Navigator.pop(context);
            },
            child: Text("Submit"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("User Feedback / Disputes", style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF1b3a54),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(12),
            child: DropdownButton<String>(
              value: selectedStatus,
              items: ['All', 'Unread', 'Reviewed'].map((status) {
                return DropdownMenuItem(value: status, child: Text(status));
              }).toList(),
              onChanged: (val) => setState(() => selectedStatus = val!),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: (selectedStatus == 'All')
                  ? FirebaseFirestore.instance.collection('feedbacks').orderBy('Date', descending: true).snapshots()
                  : FirebaseFirestore.instance
                  .collection('feedbacks')
                  .where('Status', isEqualTo: selectedStatus)
                  .orderBy('Date', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                  return Center(child: Text("No feedbacks found."));

                final feedbacks = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: feedbacks.length,
                  itemBuilder: (context, index) {
                    final data = feedbacks[index].data() as Map<String, dynamic>;
                    final dateFormatted = DateFormat('yyyy-MM-dd – HH:mm').format(
                      (data['Date'] as Timestamp).toDate(),
                    );

                    return Card(
                      margin: EdgeInsets.all(12),
                      child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        future: FirebaseFirestore.instance
                            .collection('users')
                            .doc(data['UserID'])
                            .get(),
                        builder: (context, userSnap) {
                          if (!userSnap.hasData || !userSnap.data!.exists) {
                            return ListTile(title: Text("Loading user info..."));
                          }

                          final userData = userSnap.data!.data()!;
                          final uname = userData['UName'] ?? data['UserID'];

                          return ListTile(
                            title: Text("🆔 ${data['FeedbackID']}"),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("💬 ${data['Comment']}"),
                                SizedBox(height: 6),
                                Text("📅 $dateFormatted"),
                                Text("🙍‍♂️ User: $uname"),
                                Text("🟡 Status: ${data['Status']}"),
                                if (data['Response'] != null)
                                  Text("📝 Admin Response: ${data['Response']}"),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () {
                                        FirebaseFirestore.instance
                                            .collection('feedbacks')
                                            .doc(data['FeedbackID'])
                                            .update({'Status': 'Reviewed'});
                                      },
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                      child: Text("Mark as Reviewed"),
                                    ),
                                    SizedBox(width: 10),
                                    ElevatedButton(
                                      onPressed: () =>
                                          _showRespondDialog(context, data['FeedbackID']),
                                      child: Text("Respond"),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            isThreeLine: true,
                          );
                        },
                      )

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

