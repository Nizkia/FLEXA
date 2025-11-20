import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:csv/csv.dart';
import 'dart:html' as html;

class UserReportView extends StatefulWidget {
  const UserReportView({Key? key}) : super(key: key);

  @override
  _UserReportViewState createState() => _UserReportViewState();
}

class _UserReportViewState extends State<UserReportView> {
  List<Map<String, dynamic>> allUsers = [];
  List<Map<String, dynamic>> filteredUsers = [];

  int totalCustomers = 0;
  int totalProviders = 0;
  int activeProviders = 0;
  int currentPage = 0;
  final int rowsPerPage = 2;

  String selectedRole = 'All';
  String searchKeyword = '';

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    List<Map<String, dynamic>> users = [];

    final userSnap = await FirebaseFirestore.instance.collection('users').get();
    final provSnap = await FirebaseFirestore.instance.collection('serviceprov').get();

    final provMap = {
      for (var doc in provSnap.docs) doc.id: doc.data()
    };

    int customerCount = 0;
    int providerCount = 0;
    int activeCount = 0;

    for (var doc in userSnap.docs) {
      final uid = doc.id;
      final data = doc.data();
      final roles = data['URole'] is List ? List<String>.from(data['URole']) : [data['URole']];

      // Count totals
      final isCustomer = roles.contains('customer');
      final isProvider = roles.contains('serviceprov');
      if (isCustomer) customerCount++;
      if (isProvider) providerCount++;

      bool? avail;
      if (isProvider && provMap.containsKey(uid)) {
        final rawStatus = provMap[uid]?['AvailStatus'];
        if (rawStatus is bool) {
          avail = rawStatus;
        } else {
          avail = false; // fallback if field exists but is wrong type
        }
      } else {
        avail = null; // for non-providers
      }


      users.add({
        'UserID': uid,
        'UName': data['UName'] ?? '-',
        'UEmail': data['UEmail'] ?? '-',
        'URole': roles,
        'AvailStatus': avail,
      });
    }

    setState(() {
      allUsers = users;
      filteredUsers = users;
      totalCustomers = customerCount;
      totalProviders = providerCount;
      activeProviders = activeCount;
    });
  }




  void filterUsers() {
    List<Map<String, dynamic>> temp = allUsers.where((user) {
      final roles = user['URole'] is List ? List<String>.from(user['URole']) : [user['URole']];
      bool matchesRole = false;

      switch (selectedRole) {
        case 'Customer':
          matchesRole = roles.contains('customer') && !roles.contains('serviceprov');
          break;
        case 'Service Provider':
          matchesRole = roles.contains('serviceprov') && !roles.contains('customer');
          break;
        case 'Multi-Role':
          matchesRole = roles.contains('customer') && roles.contains('serviceprov');
          break;
        default:
          matchesRole = true;
      }

      final matchesKeyword = user['UName'].toLowerCase().contains(searchKeyword.toLowerCase()) ||
          user['UEmail'].toLowerCase().contains(searchKeyword.toLowerCase());

      return matchesRole && matchesKeyword;
    }).toList();

    setState(() {
      filteredUsers = temp;
      currentPage = 0;
    });
  }



  void exportToCSV() {
    List<List<String>> rows = [
      ['UserID', 'UName', 'UEmail', 'URole', 'AvailStatus']
    ];

    for (var user in filteredUsers) {
      final roles = user['URole'] is List
          ? (user['URole'] as List).join(', ')
          : user['URole'].toString();

      rows.add([
        user['UserID'],
        user['UName'],
        user['UEmail'],
        roles,
        user['AvailStatus']?.toString() ?? '-',
      ]);
    }

    String csvData = const ListToCsvConverter().convert(rows);
    final blob = html.Blob([csvData]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', 'user_report.csv')
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  Widget buildRoleFilterChips() {
    final filters = ['All', 'Customer', 'Service Provider', 'Multi-Role'];

    return Wrap(
      spacing: 12,
      children: filters.map((filter) {
        return ChoiceChip(
          label: Text(filter),
          selected: selectedRole == filter,
          onSelected: (_) {
            setState(() {
              selectedRole = filter;
              filterUsers(); // update logic to handle chips
            });
          },
          selectedColor: Color(0xFF1b3a54),
          backgroundColor: Colors.grey[200],
          labelStyle: TextStyle(
            color: selectedRole == filter ? Colors.white : Color(0xFF1b3a54),
            fontWeight: FontWeight.w500,
          ),
        );
      }).toList(),
    );
  }


  Widget buildSummaryCard(String title, int value) {
    return Container(
      width: 180,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFfcfaf5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFF1b3a54), width: 1.5),
      ),
      child: Column(
        children: [
          Text('$value', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1b3a54))),
          SizedBox(height: 6),
          Text(title, textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF1b3a54))),
        ],
      ),
    );
  }

  Widget buildPieChart(String title, List<PieChartSectionData> sections) {
    return Column(
      children: [
        Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1b3a54))),
        SizedBox(
          height: 200, // Increased size
          child: PieChart(PieChartData(
            sections: sections,
            centerSpaceRadius: 0,
            sectionsSpace: 2,
          )),
        ),
      ],
    );
  }


  List<PieChartSectionData> getRoleDistribution() {
    final total = totalCustomers + totalProviders;

    double percent(double value) => total > 0 ? (value / total * 100) : 0;

    return [
      PieChartSectionData(
        value: totalCustomers.toDouble(),
        title: 'Customer\n${percent(totalCustomers.toDouble()).toStringAsFixed(1)}%',
        color: Colors.orange,
        radius: 50,
      ),
      PieChartSectionData(
        value: totalProviders.toDouble(),
        title: 'Provider\n${percent(totalProviders.toDouble()).toStringAsFixed(1)}%',
        color: Color(0xFF00BCD4),
        radius: 50,
      ),
    ];
  }


  List<PieChartSectionData> getAvailabilityDistribution() {
    final total = totalProviders;
    double percent(double value) => total > 0 ? (value / total * 100) : 0;

    final unavailableCount = totalProviders - activeProviders;

    return [
      PieChartSectionData(
        value: activeProviders.toDouble(),
        title: 'Available\n${percent(activeProviders.toDouble()).toStringAsFixed(1)}%',
        color: Colors.green,
        radius: 50,
      ),
      PieChartSectionData(
        value: unavailableCount.toDouble(),
        title: 'Unavailable\n${percent(unavailableCount.toDouble()).toStringAsFixed(1)}%',
        color: Color(0xFF00BCD4),
        radius: 50,
      ),
    ];
  }


  @override
  Widget build(BuildContext context) {
    final totalUsers = totalCustomers + totalProviders;

    int startIndex = currentPage * rowsPerPage;
    int endIndex = (startIndex + rowsPerPage > filteredUsers.length)
        ? filteredUsers.length
        : startIndex + rowsPerPage;
    List<Map<String, dynamic>> pagedUsers = filteredUsers.sublist(startIndex, endIndex);
    final totalPages = (filteredUsers.length / rowsPerPage).ceil();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF1b3a54),
        elevation: 0,
        title: Text('User Report', style: TextStyle(color: Color(0xFFfcfaf5))),
        iconTheme: IconThemeData(color: Color(0xFFfcfaf5)),
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 24,
                  runSpacing: 24,
                  children: [
                    buildSummaryCard('Total Users', totalUsers),
                    buildSummaryCard('Total Customers', totalCustomers),
                    buildSummaryCard('Total Providers', totalProviders),
                    buildSummaryCard('Active Providers', activeProviders),
                  ],
                ),
              ),
              SizedBox(height: 32),
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Color(0xFF1b3a54), width: 1.5),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 700), // control width here
                  child: Row(
                    children: [
                      Expanded(child: buildPieChart('User Role Distribution', getRoleDistribution())),
                      SizedBox(width: 24),
                      Expanded(child: buildPieChart('Provider Availability', getAvailabilityDistribution())),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 32),

              // Chip Filter + Search Row
              SizedBox(height: 32),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 12,
                  children: ['All', 'Customer', 'Service Provider', 'Multi-Role'].map((filter) {
                    return ChoiceChip(
                      label: Text(filter),
                      selected: selectedRole == filter,
                      onSelected: (_) {
                        setState(() {
                          selectedRole = filter;
                          filterUsers();
                        });
                      },
                      selectedColor: Color(0xFF1b3a54),
                      backgroundColor: Colors.grey[200],
                      labelStyle: TextStyle(
                        color: selectedRole == filter ? Colors.white : Color(0xFF1b3a54),
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (value) {
                        setState(() {
                          searchKeyword = value;
                          filterUsers();
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search by name or email',
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: fetchUserData,
                    icon: Icon(Icons.refresh, color: Color(0xFF1b3a54)),
                    label: Text("Refresh"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFFfcfaf5),
                      foregroundColor: Color(0xFF1b3a54),
                      elevation: 0,
                      side: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      textStyle: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: exportToCSV,
                    icon: Icon(Icons.import_export, color: Color(0xFF1b3a54),),
                    label: Text("Export"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFFfcfaf5),
                      foregroundColor: Color(0xFF1b3a54),
                      elevation: 0,
                      side: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      textStyle: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

// Data Table
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Container(
                  width: 1450,
                child: DataTable(
                  columnSpacing: 20,
                  headingRowColor: MaterialStateProperty.all(Color(0xFF1b3a54)),
                  headingTextStyle: TextStyle(color: Color(0xFFfcfaf5), fontWeight: FontWeight.bold),
                  dataTextStyle: TextStyle(fontSize: 14),
                  columns: const [
                    DataColumn(label: Text('UserID')),
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Role')),
                    DataColumn(label: Text('Availability')),
                  ],
                  rows: pagedUsers.map((user) {
                    final roles = user['URole'] is List ? List<String>.from(user['URole']) : [user['URole']];
                    String displayRole = roles.contains('customer') && roles.contains('serviceprov')
                        ? 'Multi-Role'
                        : roles.contains('serviceprov')
                        ? 'Service Provider'
                        : 'Customer';

                    return DataRow(cells: [
                      DataCell(Text(user['UserID'] ?? '-')),
                      DataCell(Text(user['UName'] ?? '-')),
                      DataCell(Text(user['UEmail'] ?? '-')),
                      DataCell(Text(displayRole)),
                      DataCell(Text(displayRole == 'Service Provider' || displayRole == 'Multi-Role'
                          ? (user['AvailStatus'] == true ? 'Available' : 'Unavailable')
                          : '-')),
                    ]);
                  }).toList(),
                ),
                ),
              ),

              // Pagination Controls
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left),
                    onPressed: currentPage > 0
                        ? () => setState(() => currentPage--)
                        : null,
                  ),
                  Text(
                    "Page ${currentPage + 1} of $totalPages",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right),
                    onPressed: (currentPage + 1 < totalPages)
                        ? () => setState(() => currentPage++)
                        : null,

                  ),
                ],
              ),

            ],
          ),
        ),
      ),
    );
  }

}
