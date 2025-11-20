import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'dart:convert';
import 'dart:html' as html;
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';


class BookingReportView extends StatefulWidget {
  @override
  _BookingReportViewState createState() => _BookingReportViewState();
}

class BookingDataSource extends DataTableSource {
  final List<Map<String, dynamic>> bookings;
  final String Function(String) formatDate;
  final Widget Function(String) buildStatusChip;
  final Widget Function(String) buildPaymentChip;

  BookingDataSource(
      this.bookings, {
        required this.formatDate,
        required this.buildStatusChip,
        required this.buildPaymentChip,
      });

  @override
  DataRow? getRow(int index) {
    if (index >= bookings.length) return null;
    final data = bookings[index];

    return DataRow.byIndex(
      index: index,
      cells: [
        DataCell(Text(data['BookingID'])),
        DataCell(Text(formatDate(data['Date']))),
        DataCell(Text(data['CustomerName'])),
        DataCell(Text(data['ProviderName'])),
        DataCell(Text(data['ServiceID'])),
        DataCell(Text(data['ServiceName'])),
        DataCell(Text(data['PackageName'] ?? '-')),
        DataCell(Text("${data['StartTime']} - ${data['EndTime']}")),
        DataCell(buildStatusChip(data['BookingStatus'])),
        DataCell(buildPaymentChip(data['PaymentStatus'])),
        DataCell(Text("RM ${data['Amount']?.toStringAsFixed(2) ?? '-'}")),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => bookings.length;

  @override
  int get selectedRowCount => 0;
}



class _BookingReportViewState extends State<BookingReportView> {
  List<Map<String, dynamic>> allBookings = [];
  List<Map<String, dynamic>> filteredBookings = [];

  DateTime? selectedDate;
  String selectedStatus = 'All';
  bool isLoading = true;
  TextEditingController searchController = TextEditingController();
  String searchKeyword = '';
  int _sortColumnIndex = 0;
  bool _sortAscending = true;



  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  Future<void> loadBookings() async {
    final data = await fetchBookingReportData();
    setState(() {
      allBookings = data;
      filteredBookings = data;
      isLoading = false;
    });
  }

  Map<String, int> getBookingStatusCounts() {
    Map<String, int> counts = {
      'Pending': 0,
      'Confirmed': 0,
      'Completed': 0,
      'Rejected': 0,
    };

    for (var booking in filteredBookings) {
      final status = booking['BookingStatus'];
      if (counts.containsKey(status)) {
        counts[status] = counts[status]! + 1;
      }
    }

    return counts;
  }

  Map<String, String> serviceCatNameCache = {};

  Future<String> getServiceCategoryName(String serviceId) async {
    if (serviceCatNameCache.containsKey(serviceId)) {
      return serviceCatNameCache[serviceId]!;
    }

    final serviceSnap = await FirebaseFirestore.instance.collection('services').doc(serviceId).get();
    final service = serviceSnap.data();
    final catId = service?['ServiceCatID'];

    if (catId != null) {
      final catSnap = await FirebaseFirestore.instance.collection('service_category').doc(catId).get();
      final catName = catSnap.data()?['ServiceCatName']?.trim() ?? 'Unknown';
      serviceCatNameCache[serviceId] = catName;
      return catName;
    }

    return 'Unknown';
  }

  String formatDate(String rawDate) {
    try {
      final parsed = DateTime.parse(rawDate);
      return DateFormat('dd MMM yyyy').format(parsed); // e.g., 12 Jun 2025
    } catch (e) {
      return rawDate; // fallback if format breaks
    }
  }

  Future<Map<String, int>> getBookingCountByCategory() async {
    Map<String, int> countByCategory = {};

    for (var booking in filteredBookings) {
      final serviceId = booking['ServiceID'];
      final catName = await getServiceCategoryName(serviceId);

      countByCategory[catName] = (countByCategory[catName] ?? 0) + 1;
    }

    return countByCategory;
  }

  Map<String, double> getRevenueByStatus() {
    Map<String, double> totals = {
      'Pending': 0,
      'Confirmed': 0,
      'Completed': 0,
      'Rejected': 0,
    };

    for (var booking in filteredBookings) {
      final status = booking['BookingStatus'];
      final amount = booking['Amount'] ?? 0;
      if (totals.containsKey(status)) {
        totals[status] = totals[status]! + amount;
      }
    }

    return totals;
  }

  Future<Map<String, double>> getRevenueByCategory() async {
    Map<String, double> totals = {};

    for (var booking in filteredBookings) {
      final amount = booking['Amount'] ?? 0.0;
      final serviceId = booking['ServiceID'];
      final catName = await getServiceCategoryName(serviceId);

      totals[catName] = (totals[catName] ?? 0) + amount;
    }

    return totals;
  }



  Future<void> exportToCSV() async {
    List<List<dynamic>> rows = [];

    // Header
    rows.add([
      "BookingID",
      "Date",
      "Customer",
      "Provider",
      "Service",
      "Package",
      "Time",
      "Status",
      "Payment",
      "Amount"
    ]);

    // Data
    for (var booking in filteredBookings) {
      rows.add([
        booking['BookingID'],
        booking['Date'],
        booking['CustomerName'],
        booking['ProviderName'],
        booking['ServiceName'],
        booking['PackageName'],
        "${booking['StartTime']} - ${booking['EndTime']}",
        booking['BookingStatus'],
        booking['PaymentStatus'],
        booking['Amount']?.toString() ?? '-',
      ]);
    }

    // Convert to CSV
    String csv = const ListToCsvConverter().convert(rows);
    final blob = html.Blob([utf8.encode(csv)]);
    final url = html.Url.createObjectUrlFromBlob(blob);

    final anchor = html.AnchorElement(href: url)
      ..setAttribute("download", "booking_report.csv")
      ..click();

    html.Url.revokeObjectUrl(url);
  }

  void filterBookings() {
    setState(() {
      filteredBookings = allBookings.where((booking) {
        final matchesDate = selectedDate == null ||
            booking['Date'] ==
                "${selectedDate!.year.toString().padLeft(4, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}";

        final matchesStatus =
            selectedStatus == 'All' || booking['BookingStatus'] == selectedStatus;

        final matchesSearch = searchKeyword.isEmpty ||
            booking['BookingID'].toLowerCase().contains(searchKeyword.toLowerCase()) ||
            booking['CustomerName'].toLowerCase().contains(searchKeyword.toLowerCase()) ||
            booking['ProviderName'].toLowerCase().contains(searchKeyword.toLowerCase()) ||
            booking['ServiceName'].toLowerCase().contains(searchKeyword.toLowerCase());

        return matchesDate && matchesStatus && matchesSearch;
      }).toList();
    });
  }


  Future<List<Map<String, dynamic>>> fetchBookingReportData() async {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final bookingSnapshot = await firestore.collection('bookings').get();
    List<Map<String, dynamic>> reportList = [];

    for (var bookingDoc in bookingSnapshot.docs) {
      final booking = bookingDoc.data();
      final serviceID = booking['ServiceID'];
      final packageID = booking['PackageID'];
      final paymentID = booking['PaymentID'];

      // Get service info
      final serviceSnap = await firestore.collection('services').doc(serviceID).get();
      final service = serviceSnap.data();
      final serviceName = service?['ServiceName'] ?? '-';
      final providerID = service?['UserID_SP'];

      // Get package info
      String? packageName;
      if (packageID != null) {
        final packageSnap = await firestore.collection('packages').doc(packageID).get();
        packageName = packageSnap.data()?['PackageName'];
      }

      // Get customer info
      final customerSnap =
      await firestore.collection('users').doc(booking['UserID_Cust']).get();
      final customerName = customerSnap.data()?['UName'] ?? '-';

      // Get service provider info
      final providerSnap =
      await firestore.collection('users').doc(providerID).get();
      final providerName = providerSnap.data()?['UName'] ?? '-';

      // Get payment info
      double? amount;
      String paymentStatus = '-';
      if (paymentID != null) {
        final paymentSnap =
        await firestore.collection('payments').doc(paymentID).get();
        final payment = paymentSnap.data();
        amount = payment?['Amount']?.toDouble();
        paymentStatus = payment?['PaymentStatus'] ?? '-';
      }

      reportList.add({
        'BookingID': booking['BookingID'],
        'Date': booking['Date'],
        'CustomerName': customerName,
        'ProviderName': providerName,
        'ServiceID': serviceID,
        'ServiceName': serviceName,
        'PackageName': packageName ?? '-',
        'StartTime': booking['StartTime'],
        'EndTime': booking['EndTime'],
        'BookingStatus': booking['BookingStatus'],
        'PaymentStatus': paymentStatus,
        'Amount': amount
      });
    }

    return reportList;
  }

  Widget buildBookingStatusBarChart() {
    final data = getBookingStatusCounts();
    final keys = data.keys.toList();

    return Container(
      height: 300, // slightly increased height to fit title
      margin: EdgeInsets.only(top: 20, bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Operational Booking Breakdown by Status",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              fontFamily: 'Poppins',
            ),
          ),
          SizedBox(height: 16),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: (data.values.isNotEmpty
                    ? data.values.reduce((a, b) => a > b ? a : b)
                    : 1)
                    .toDouble() +
                    1,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, _) {
                        int i = value.toInt();
                        if (i < 0 || i >= keys.length) return Text('');
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            keys[i],
                            style: TextStyle(fontSize: 12, fontFamily: 'Poppins'),
                          ),
                        );
                      },
                      reservedSize: 40,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 32),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(keys.length, (index) {
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: data[keys[index]]!.toDouble(),
                        width: 20,
                        color: Color(0xFF1b3a54),
                      )
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget buildPieChart(Map<String, num> data, String title, {bool isRevenue = false}) {
    final total = data.values.fold<num>(0, (a, b) => a + b);
    final List<Color> colors = [
      Color(0xFF1b3a54), // FLEXA brand navy
      Color(0xFF4CAF50), // Green
      Color(0xFFFF9800), // Orange
      Color(0xFFF44336), // Red
      Color(0xFF9C27B0), // Purple
      Color(0xFF00BCD4), // Cyan
      Color(0xFF795548), // Brown
      Color(0xFF607D8B), // Blue Grey
    ];

    return Container(
      margin: EdgeInsets.only(top: 16, bottom: 24),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4),
          Text(
            isRevenue
                ? "Total Revenue: RM ${total.toStringAsFixed(2)}"
                : "Total Bookings: $total",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 20),

          // Chart centered
          Expanded(
            flex: 2,
            child: Center(
              child: SizedBox(
                width: 220,
                height: 220,
                child: PieChart(
                  PieChartData(centerSpaceRadius: 50,
                    sectionsSpace: 2,
                    sections: data.entries.toList().asMap().entries.map((entry) {
                      int index = entry.key;
                      String key = entry.value.key;
                      num value = entry.value.value;
                      final percent = total == 0 ? 0 : (value / total * 100);
                      return PieChartSectionData(
                        value: value.toDouble(),
                        title: "${percent.toStringAsFixed(1)}%",
                        radius: 90,
                        color: colors[index % colors.length],
                        titleStyle: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        borderSide: BorderSide(color: Colors.white, width: 2),
                      );
                    }).toList(),),
                ),
              ),
            ),
          ),



          SizedBox(height: 24),

          // Legend below, centered
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: data.entries.toList().asMap().entries.map((entry) {
              int index = entry.key;
              String key = entry.value.key;
              num value = entry.value.value;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors[index % colors.length],
                    ),
                  ),
                  SizedBox(width: 6),
                  Text(
                    isRevenue
                        ? "$key (RM ${value.toStringAsFixed(2)})"
                        : "$key ($value)",
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }


  Widget buildStatusChip(String status) {
    Color bg;
    Color text;
    switch (status.toLowerCase()) {
      case 'pending':
        bg = Colors.orange.shade100;
        text = Colors.orange.shade800;
        break;
      case 'confirmed':
        bg = Colors.green.shade100;
        text = Colors.green.shade800;
        break;
      case 'completed':
        bg = Colors.blue.shade100;
        text = Colors.blue.shade800;
        break;
      case 'rejected':
        bg = Colors.red.shade100;
        text = Colors.red.shade800;
        break;
      default:
        bg = Colors.grey.shade200;
        text = Colors.grey.shade700;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontFamily: 'Poppins',
          color: text,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget buildPaymentChip(String status) {
    Color bg;
    Color text;
    switch (status.toLowerCase()) {
      case 'confirmed':
        bg = Colors.green.shade100;
        text = Colors.green.shade800;
        break;
      case 'verified':
        bg = Colors.teal.shade100;
        text = Colors.teal.shade800;
        break;
      case 'awaitingverification':
        bg = Colors.purple.shade100;
        text = Colors.purple.shade800;
        break;
      case 'pending':
        bg = Colors.orange.shade100;
        text = Colors.orange.shade800;
        break;
      default:
        bg = Colors.grey.shade200;
        text = Colors.grey.shade700;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontFamily: 'Poppins',
          color: text,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }


  Widget buildStatusFilterSummary() {
    final statusCounts = getBookingStatusCounts();

    final List<Map<String, dynamic>> statusOptions = [
      {'label': 'Pending', 'icon': '📊', 'color': Colors.orange},
      {'label': 'Confirmed', 'icon': '✅', 'color': Colors.green},
      {'label': 'Completed', 'icon': '✔️', 'color': Colors.blue},
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: statusOptions.map((status) {
        final label = status['label'] as String;
        final count = statusCounts[label] ?? 0;
        final isSelected = selectedStatus == label;

        return GestureDetector(
          onTap: () {
            setState(() {
              // Toggle behavior
              selectedStatus = isSelected ? 'All' : label;
              filterBookings();
            });
          },
          child: Chip(
            label: Text(
              "${status['icon']} $count $label",
              style: TextStyle(fontFamily: 'Poppins'),
            ),
            backgroundColor: isSelected
                ? status['color'].withOpacity(0.2)
                : Colors.grey.shade100,
            side: BorderSide(color: status['color']),
            shape: StadiumBorder(),
          ),
        );
      }).toList(),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFfcfaf5),
      appBar: AppBar(
        backgroundColor: Color(0xFF1b3a54),
        foregroundColor: Colors.white, // make back icon & title white
        title: Text("Booking Report", style: TextStyle(fontFamily: 'Poppins')),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: TextField(
                controller: searchController,
                onChanged: (value) {
                  searchKeyword = value;
                  filterBookings();
                },
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search Booking ID, Customer, Provider, or Service',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Export Button
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: exportToCSV,
                icon: Icon(Icons.download, color: Color(0xFFfcfaf5),),
                label: Text("Export CSV"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF1b3a54),
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            SizedBox(height: 16),

            // Filters
            Row(
              children: [
                DropdownButton<String>(
                  value: selectedStatus,
                  onChanged: (value) {
                    setState(() {
                      selectedStatus = value!;
                      filterBookings();
                    });
                  },
                  items: ['All', 'Pending', 'Confirmed', 'Completed', 'Rejected']
                      .map((status) => DropdownMenuItem(
                    value: status,
                    child: Text(status),
                  ))
                      .toList(),
                ),
                SizedBox(width: 20),
                ElevatedButton(
                  onPressed: () async {
                    DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2026),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedDate = picked;
                        filterBookings();
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFfcfaf5),
                    foregroundColor: Color(0xFF1b3a54),
                    side: BorderSide(color: Color(0xFF1b3a54), width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12), // 1.5 rem ≈ 12px
                    ),
                    textStyle: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: Text(
                    selectedDate == null
                        ? 'Filter by Date'
                        : 'Date: ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                  ),
                ),

                SizedBox(width: 10),
                if (selectedDate != null)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        selectedDate = null;
                        filterBookings();
                      });
                    },
                    child: Text("Clear Date"),
                  ),
              ],
            ),

            SizedBox(height: 20),

            // 📊 CHARTS
            buildBookingStatusBarChart(),
            DefaultTabController(
              length: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 12),
                  Container(
                    height: 600,
                    child: DefaultTabController(
                      length: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TabBar(
                            labelColor: Color(0xFF1b3a54),
                            unselectedLabelColor: Colors.black54,
                            labelStyle: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            unselectedLabelStyle: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.normal,
                              fontSize: 14,
                            ),
                            indicatorColor: Color(0xFF1b3a54),
                            tabs: [
                              Tab(text: "📊 Bookings by Category"),
                              Tab(text: "💰 Revenue by Status"),
                              Tab(text: "📋 Revenue by Category"),
                            ],
                          ),

                          SizedBox(height: 12),
                              Flexible(
                              child: TabBarView(
                              children: [
                                // Tab 1: Bookings by Category
                                FutureBuilder(
                                  future: getBookingCountByCategory(),
                                  builder: (context, snapshot) {
                                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                                      return Center(child: Text("No booking data."));
                                    }
                                    return buildPieChart(snapshot.data as Map<String, num>, 'Booking Distribution by Service Category');
                                  },
                                ),
                                // Tab 2: Revenue by Status
                                buildPieChart(getRevenueByStatus(), 'Revenue Contribution by Booking Status', isRevenue: true),
                                // Tab 3: Revenue by Category
                                FutureBuilder(
                                  future: getRevenueByCategory(),
                                  builder: (context, snapshot) {
                                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                                      return Center(child: Text("No revenue data."));
                                    }
                                    return buildPieChart(snapshot.data as Map<String, num>, 'Revenue Contribution by Category', isRevenue: true);
                                  },
                                ),
                              ],
                            ),
                              ),
                        ],
                      ),
                    ),

                  ),
                ],
              ),
            ),

            // FutureBuilder(
            //   future: getBookingCountByCategory(),
            //   builder: (context, snapshot) {
            //     if (!snapshot.hasData) return SizedBox();
            //     return buildPieChart(snapshot.data as Map<String, num>, 'Bookings by Service Category');
            //   },
            // ),

            // FutureBuilder(
            //   future: getRevenueByCategory(),
            //   builder: (context, snapshot) {
            //     if (!snapshot.hasData) return SizedBox();
            //     return buildPieChart(snapshot.data as Map<String, num>, 'Revenue by Service Category');
            //   },
            // ),

            SizedBox(height: 20),
            SizedBox(height: 16),
            Text("Filter by Booking Status", style: TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
            SizedBox(height: 8),

            buildStatusFilterSummary(),
            SizedBox(height: 16),

            // 🧾 Table
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                constraints: BoxConstraints(maxWidth: 1500),
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: PaginatedDataTable(
                  header: Text("Booking Report Table", style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
                  columns: [
                    DataColumn(label: Text("BookingID")),
                    DataColumn(label: Text("Date")),
                    DataColumn(label: Text("Customer")),
                    DataColumn(label: Text("Provider")),
                    DataColumn(label: Text("ServiceID")),
                    DataColumn(label: Text("Service")),
                    DataColumn(label: Text("Package")),
                    DataColumn(label: Text("Time")),
                    DataColumn(label: Text("Status")),
                    DataColumn(label: Text("Payment")),
                    DataColumn(label: Text("Amount")),
                  ],
                  source: BookingDataSource(
                    filteredBookings,
                    formatDate: formatDate,
                    buildStatusChip: buildStatusChip,
                    buildPaymentChip: buildPaymentChip,
                  ),
                  rowsPerPage: 5,
                  showFirstLastButtons: true,
                  sortColumnIndex: _sortColumnIndex,
                  sortAscending: _sortAscending,
                )

              ),
            ),
          ],
        ),
      ),

    );
  }
}
