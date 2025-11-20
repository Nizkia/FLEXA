import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// keep your imports:
import 'AdminPaymentApprovalView.dart';
import 'package:flexa_app_nizi/views/admin/disputes_view.dart';
import 'package:flexa_app_nizi/views/admin/admin_categories_view.dart';
import 'package:flexa_app_nizi/views/admin/providers_page_view.dart';
import 'package:flexa_app_nizi/views/admin/admin_withdrawals_view.dart';
import 'package:flexa_app_nizi/views/admin/reports/booking_report_view.dart';
import 'package:flexa_app_nizi/views/admin/reports/user_report_view.dart';

class AdminDashboard extends StatelessWidget {
  AdminDashboard({super.key});

  final Color kNavy = const Color(0xFF1b3a54);
  final Color kIvory = const Color(0xFFfcfaf5);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // ========== Sidebar (unchanged) ==========
          Container(
            width: 250,
            color: kNavy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DrawerHeader(
                  child: Text('FLEXA Admin',
                      style: TextStyle(color: Colors.white, fontSize: 20)),
                ),
                buildNavItem(Icons.dashboard, "Dashboard", () {}),
                buildNavItem(Icons.people, "Providers", () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ProvidersPage()));
                }),
                buildNavItem(Icons.payments, "Transactions", () {
                  Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AdminPaymentApprovalView()));
                }),
                buildNavItem(Icons.warning, "Disputes", () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => DisputesView()));
                }),
                buildNavItem(Icons.category, "Categories", () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => AdminCategoriesView()));
                }),
                buildNavItem(Icons.campaign, "Withdrawal Requests", () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => AdminWithdrawalsView()));
                }),
                Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: const Icon(Icons.bar_chart, color: Colors.white),
                    title: const Text("Reports",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                    collapsedIconColor: Colors.white,
                    iconColor: Colors.white,
                    children: [
                      ListTile(
                        title: const Text("Booking Report",
                            style: TextStyle(color: Colors.white)),
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(
                              builder: (_) => BookingReportView()));
                        },
                      ),
                      ListTile(
                        title: const Text("User Report",
                            style: TextStyle(color: Colors.white)),
                        onTap: () {
                          Navigator.push(context,
                              MaterialPageRoute(builder: (_) => UserReportView()));
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ========== Content ==========
          Expanded(
            child: Column(
              children: [
                // Top bar
                Container(
                  height: 60,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Dashboard",
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: kNavy)),
                      CircleAvatar(
                        backgroundColor: Colors.grey[300],
                        child: Icon(Icons.person, color: kNavy),
                      )
                    ],
                  ),
                ),

                // Main content
                Expanded(
                  child: Container(
                    color: kIvory,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // KPI cards (responsive wrap)
                          Wrap(
                            runSpacing: 16,
                            spacing: 16,
                            children: [
                              _KpiCard(
                                title: "Total Users",
                                icon: Icons.group,
                                color: kNavy,
                                stream: FirebaseFirestore.instance
                                    .collection('users')
                                    .snapshots(),
                              ),
                              _KpiCard(
                                title: "Providers",
                                icon: Icons.handyman,
                                color: kNavy,
                                stream: FirebaseFirestore.instance
                                    .collection('serviceprov')
                                    .snapshots(),
                              ),
                              _KpiCard(
                                title: "Pending Certifications",
                                icon: Icons.workspace_premium,
                                color: kNavy,
                                stream: FirebaseFirestore.instance
                                    .collection('certificates')
                                    .where('Status', isEqualTo: 'AwaitingVerification')
                                    .snapshots(),
                              ),
                              _KpiCard(
                                title: "Pending Payments",
                                icon: Icons.receipt_long,
                                color: kNavy,
                                stream: FirebaseFirestore.instance
                                    .collection('payments')
                                    .where('PaymentStatus', isEqualTo: 'AwaitingVerification')
                                    .snapshots(),
                              ),
                              _KpiCard(
                                title: "Withdrawals Pending",
                                icon: Icons.account_balance_wallet,
                                color: kNavy,
                                stream: FirebaseFirestore.instance
                                    .collection('withdrawals')
                                    .where('Status', isEqualTo: 'Pending')
                                    .snapshots(),
                              ),
                              _KpiCard(
                                title: "Open Disputes",
                                icon: Icons.report_gmailerrorred,
                                color: kNavy,
                                // FIX: feedbacks (plural)
                                stream: FirebaseFirestore.instance
                                    .collection('feedbacks')
                                    .where('Status', isEqualTo: 'Unread')
                                    .snapshots(),
                              ),

                            ],
                          ),

                          const SizedBox(height: 24),

                          // Quick Actions
                          _SectionHeader(title: "Quick Actions", color: kNavy),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _QuickAction(
                                label: "Verify Payments",
                                icon: Icons.verified,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AdminPaymentApprovalView()),
                                ),
                              ),
                              _QuickAction(
                                label: "Review Disputes",
                                icon: Icons.forum,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => DisputesView()),
                                ),
                              ),
                              _QuickAction(
                                label: "Approve Certificates",
                                icon: Icons.workspace_premium,
                                onTap: () {
                                  // if you have a dedicated cert page, navigate there
                                  // else navigate to Providers and filter
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => ProvidersPage()),
                                  );
                                },
                              ),
                              _QuickAction(
                                label: "Process Withdrawals",
                                icon: Icons.account_balance_wallet,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AdminWithdrawalsView()),
                                ),
                              ),
                              _QuickAction(
                                label: "Manage Categories",
                                icon: Icons.category,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AdminCategoriesView()),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Recent Activities (3 columns on wide screens)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth >= 1100;
                              final child = Column(
                                children: [
                                  // Row when wide, Column when narrow
                                  isWide
                                      ? Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _RecentList(
                                          title: "Recent Certifications (Awaiting)",
                                          color: kNavy,
                                          query: FirebaseFirestore.instance
                                              .collection('certificates')
                                              .where('Status', isEqualTo: 'AwaitingVerification')
                                              .orderBy('SubmittedAt', descending: true)
                                              .limit(5),
                                          itemBuilder: (doc) {
                                            final spName = doc['SPName'] ?? '—';
                                            final cat = doc['Category'] ?? '—';
                                            final ts = _readTimestamp(doc['SubmittedAt']);
                                            return "• $spName — $cat  ${ts ?? ''}";
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _RecentList(
                                          title: "Recent Payments",
                                          color: kNavy,
                                          query: FirebaseFirestore.instance
                                              .collection('payments')
                                              .orderBy('PaymentDate', descending: true)
                                              .limit(5),
                                          itemBuilder: (doc) {
                                            final amt = doc['Amount']?.toString() ?? '—';
                                            final status = doc['PaymentStatus'] ?? '—';
                                            final ts = _readTimestamp(doc['PaymentDate']);
                                            return "• RM $amt — $status  ${ts ?? ''}";
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _RecentList(
                                          title: "Recent Disputes",
                                          color: kNavy,
                                          query: FirebaseFirestore.instance
                                              .collection('feedbacks')
                                              .orderBy('Date', descending: true)
                                              .limit(5),
                                          itemBuilder: (doc) {
                                            // FIX: use UserID instead of UName
                                            final userId = doc['UserID'] ?? '—';
                                            final status = doc['Status'] ?? '—';
                                            final ts = _readTimestamp(doc['Date']);
                                            return "• $userId — $status  ${ts ?? ''}";
                                          },
                                        ),

                                      ),
                                    ],
                                  )
                                      : Column(
                                    children: [
                                      _RecentList(
                                        title: "Recent Certifications (Awaiting)",
                                        color: kNavy,
                                        query: FirebaseFirestore.instance
                                            .collection('certificates')
                                            .where('Status', isEqualTo: 'AwaitingVerification')
                                            .orderBy('SubmittedAt', descending: true)
                                            .limit(5),
                                        itemBuilder: (doc) {
                                          final spName = doc['SPName'] ?? '—';
                                          final cat = doc['Category'] ?? '—';
                                          final ts = _readTimestamp(doc['SubmittedAt']);
                                          return "• $spName — $cat  ${ts ?? ''}";
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      _RecentList(
                                        title: "Recent Payments",
                                        color: kNavy,
                                        query: FirebaseFirestore.instance
                                            .collection('payments')
                                            .orderBy('PaymentDate', descending: true)
                                            .limit(5),
                                        itemBuilder: (doc) {
                                          final amt = doc['Amount']?.toString() ?? '—';
                                          final status = doc['PaymentStatus'] ?? '—';
                                          final ts = _readTimestamp(doc['PaymentDate']);
                                          return "• RM $amt — $status  ${ts ?? ''}";
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      _RecentList(
                                        title: "Recent Disputes",
                                        color: kNavy,
                                        query: FirebaseFirestore.instance
                                            .collection('feedbacks')
                                            .orderBy('Date', descending: true)
                                            .limit(5),
                                        itemBuilder: (doc) {
                                          // FIX: use UserID instead of UName
                                          final userId = doc['UserID'] ?? '—';
                                          final status = doc['Status'] ?? '—';
                                          final ts = _readTimestamp(doc['Date']);
                                          return "• $userId — $status  ${ts ?? ''}";
                                        },
                                      ),


                                    ],
                                  ),
                                ],
                              );
                              return child;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== Helpers & small widgets =====

  static String? _readTimestamp(dynamic value) {
    try {
      if (value is Timestamp) {
        return DateFormat('dd-MM-yyyy HH:mm').format(value.toDate());
      }
      if (value is String && value.isNotEmpty) {
        final dt = DateTime.tryParse(value);
        if (dt != null) {
          return DateFormat('dd-MM-yyyy HH:mm').format(dt);
        }
      }
    } catch (_) {}
    return null;
  }

  Widget buildNavItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: onTap,
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;

  const _KpiCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
  });

  @override
  Widget build(BuildContext context) {
    final cardWidth = MediaQuery.of(context).size.width;
    final fixedWidth = cardWidth > 1400 ? 320.0 : 260.0;

    return SizedBox(
      width: fixedWidth,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
              return Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: TextStyle(
                                fontFamily: 'Poppins',
                                color: Colors.grey[800],
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(
                          count.toString(),
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              color: color,
                              fontSize: 28,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Color color;
  const _SectionHeader({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 8),
        Text(title,
            style: TextStyle(
                fontFamily: 'Poppins',
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
        const Expanded(child: Divider(height: 1, indent: 12)),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: const Color(0xFF1b3a54)),
              const SizedBox(width: 10),
              Text(label,
                  style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: Color(0xFF1b3a54),
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentList extends StatelessWidget {
  final String title;
  final Color color;
  final Query<Map<String, dynamic>> query;
  final String Function(QueryDocumentSnapshot<Map<String, dynamic>> doc)
  itemBuilder;

  const _RecentList({
    required this.title,
    required this.color,
    required this.query,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontFamily: 'Poppins',
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: query.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: LinearProgressIndicator(minHeight: 2),
                  );
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text("No recent items.",
                        style: TextStyle(color: Colors.black54)),
                  );
                }
                return Column(
                  children: docs
                      .map((d) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.fiber_manual_record,
                        size: 10, color: color),
                    title: Text(
                      itemBuilder(d),
                      style: const TextStyle(fontFamily: 'Poppins'),
                    ),
                  ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
