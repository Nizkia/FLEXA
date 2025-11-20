  import 'package:flutter/material.dart';
  import 'package:cloud_firestore/cloud_firestore.dart';
  import 'package:intl/intl.dart';

  class AddTimeSlotView extends StatefulWidget {
    final String serviceId;
    AddTimeSlotView({required this.serviceId});

    @override
    _AddTimeSlotViewState createState() => _AddTimeSlotViewState();
  }

  class _AddTimeSlotViewState extends State<AddTimeSlotView> {
    final _formKey = GlobalKey<FormState>();

    DateTime? selectedDate;
    TimeOfDay? startTime;
    TimeOfDay? endTime;
    String? selectedPackageId;
    String? selectedPackageName;
    int? selectedPackageDuration;
    List<Map<String, dynamic>> _packages = [];
    bool isLoading = true;

    @override
    void initState() {
      super.initState();
      _loadPackages();
    }

    Future<void> _loadPackages() async {
      final snapshot = await FirebaseFirestore.instance
          .collection('packages')
          .where('ServiceID', isEqualTo: widget.serviceId)
          .get();

      setState(() {
        _packages = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'PackageName': data['PackageName'],
            'PkgPrice': data['PkgPrice'],
            'Duration': data['Duration'],
          };
        }).toList();
        isLoading = false;
      });
    }

    Future<void> _pickStartTime(BuildContext context) async {
      if (selectedPackageDuration == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please select a package first.")));
        return;
      }

      final TimeOfDay? picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (picked != null) {
        final start = DateTime(2023, 1, 1, picked.hour, picked.minute);
        final end = start.add(Duration(minutes: selectedPackageDuration!));
        final calcEnd = TimeOfDay.fromDateTime(end);

        setState(() {
          startTime = picked;
          endTime = calcEnd;
        });

        _showConfirmationDialog(picked, calcEnd);
      }
    }

    void _showConfirmationDialog(TimeOfDay start, TimeOfDay end) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text("Confirm Time Slot"),
            content: Text("Add slot from ${start.format(context)} to ${end.format(context)} for \"$selectedPackageName\"?"),
            actions: [
              TextButton(
                child: Text("Cancel"),
                onPressed: () => Navigator.pop(context),
              ),
              TextButton(
                child: Text("Confirm"),
                onPressed: () {
                  Navigator.pop(context);
                  _submitSlot();
                },
              ),
            ],
          );
        },
      );
    }

    // Future<void> _submitSlot() async {
    //   if (selectedDate == null || startTime == null || endTime == null || selectedPackageName == null || selectedPackageDuration == null) {
    //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please complete all fields.")));
    //     return;
    //   }
    //
    //   final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
    //   final selectedStart = startTime!.format(context);
    //
    //   // ✅ Check for duplicate slot (same date, start time, and package)
    //   final existing = await FirebaseFirestore.instance
    //       .collection('services')
    //       .doc(widget.serviceId)
    //       .collection('TimeSlots')
    //       .where('Date', isEqualTo: formattedDate)
    //       .where('StartTime', isEqualTo: selectedStart)
    //       .where('PackageID', isEqualTo: selectedPackageId)
    //       .get();
    //
    //   if (existing.docs.isNotEmpty) {
    //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("This time slot is already added.")));
    //     return;
    //   }
    //
    //   // ✅ If not duplicate, proceed to save
    //   await FirebaseFirestore.instance
    //       .collection('services')
    //       .doc(widget.serviceId)
    //       .collection('TimeSlots')
    //       .add({
    //     'Date': formattedDate,
    //     'StartTime': selectedStart,
    //     'EndTime': endTime!.format(context),
    //     'PackageName': selectedPackageName,
    //     'PkgDuration': selectedPackageDuration,
    //     'PackageID': selectedPackageId,
    //     'isBooked': false,
    //   });
    //
    //   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Slot added!")));
    //   setState(() {
    //     startTime = null;
    //     endTime = null;
    //   });
    // }

    Future<void> _submitSlot() async {
      if (selectedDate == null || startTime == null || endTime == null || selectedPackageName == null || selectedPackageDuration == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please complete all fields.")));
        return;
      }

      final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate!);

      // Combine selectedDate + TimeOfDay into DateTime
      final selectedStartDT = DateTime(
        selectedDate!.year,
        selectedDate!.month,
        selectedDate!.day,
        startTime!.hour,
        startTime!.minute,
      );
      final selectedEndDT = DateTime(
        selectedDate!.year,
        selectedDate!.month,
        selectedDate!.day,
        endTime!.hour,
        endTime!.minute,
      );

      // Fetch all slots for the same service and date
      final existingSlotsSnapshot = await FirebaseFirestore.instance
          .collection('services')
          .doc(widget.serviceId)
          .collection('TimeSlots')
          .where('Date', isEqualTo: formattedDate)
          .get();

      for (var doc in existingSlotsSnapshot.docs) {
        final existing = doc.data();
        final existingStartTime = existing['StartTime'] ?? '';
        final existingEndTime = existing['EndTime'] ?? '';

        // Convert existing times to DateTime
        final startParts = existingStartTime.split(':');
        final endParts = existingEndTime.split(':');

        final existingStartDT = DateTime(
          selectedDate!.year,
          selectedDate!.month,
          selectedDate!.day,
          int.parse(startParts[0]),
          int.parse(startParts[1]),
        );

        final existingEndDT = DateTime(
          selectedDate!.year,
          selectedDate!.month,
          selectedDate!.day,
          int.parse(endParts[0]),
          int.parse(endParts[1]),
        );

        // Check for any overlap
        final overlap = selectedStartDT.isBefore(existingEndDT) && selectedEndDT.isAfter(existingStartDT);

        if (overlap) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Overlapping slot exists on this date.")));
          return;
        }
      }

      // If no overlap, proceed
      await FirebaseFirestore.instance
          .collection('services')
          .doc(widget.serviceId)
          .collection('TimeSlots')
          .add({
        'Date': formattedDate,
        'StartTime': '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}',
        'EndTime': '${endTime!.hour.toString().padLeft(2, '0')}:${endTime!.minute.toString().padLeft(2, '0')}',
        'PackageName': selectedPackageName,
        'PkgDuration': selectedPackageDuration,
        'PackageID': selectedPackageId,
        'isBooked': false,
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Slot added!")));
      setState(() {
        startTime = null;
        endTime = null;
      });
    }



    @override
    Widget build(BuildContext context) {
      return Scaffold(
        backgroundColor: Color(0xFFfcfaf5),
        appBar: AppBar(title: Text("Add Time Slot")),
        body: Padding(
          padding: EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // Package Dropdown (FIRST)
                isLoading
                    ? CircularProgressIndicator()
                    : LayoutBuilder(
                  builder: (context, constraints) {
                    return ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: selectedPackageId,
                        decoration: InputDecoration(
                          labelText: "Select Package",
                          border: OutlineInputBorder(),
                        ),
                        items: _packages.map((pkg) {
                          final label = "${pkg['PackageName']} (RM ${pkg['PkgPrice']})";
                          return DropdownMenuItem<String>(
                            value: pkg['id'],
                            child: Text(label, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          final pkg = _packages.firstWhere((p) => p['id'] == val);
                          setState(() {
                            selectedPackageId = val;
                            selectedPackageName = pkg['PackageName'];
                            selectedPackageDuration = pkg['Duration'];
                          });
                        },
                        validator: (value) => value == null ? "Required" : null,
                      ),
                    );
                  },
                ),


                SizedBox(height: 20),

                // Date Picker
                ListTile(
                  title: Text(selectedDate == null
                      ? "Pick Date"
                      : DateFormat('dd MMM yyyy').format(selectedDate!)),
                  trailing: Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(Duration(days: 90)),
                    );
                    if (picked != null) setState(() => selectedDate = picked);
                  },
                ),

                // Time Picker (Only Start Time)
                ListTile(
                  title: Text(startTime == null
                      ? "Pick Start Time"
                      : "${startTime!.format(context)} - ${endTime?.format(context) ?? ''}"),
                  trailing: Icon(Icons.access_time),
                  onTap: () => _pickStartTime(context),
                ),

                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      if (startTime == null || endTime == null || selectedDate == null) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please pick a time and date.")));
                      } else {
                        _submitSlot();
                      }
                    }
                  },
                  child: Text("Add Slot"),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('services')
                        .doc(widget.serviceId)
                        .collection('TimeSlots')
                        .orderBy('Date')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

                      final slots = snapshot.data!.docs;
                      if (slots.isEmpty) return Text("No time slots added yet.");

                      return ListView.builder(
                        itemCount: slots.length,
                        itemBuilder: (context, index) {
                          final slot = slots[index];
                          final isBooked = slot['isBooked'] == true;

                          return Card(
                            color: isBooked ? Colors.red[50] : Colors.green[50],
                            child: ListTile(
                              title: Text("${slot['Date']}"),
                              subtitle: Text("${slot['StartTime']} - ${slot['EndTime']} | ${slot['PackageName']}"),
                              trailing: Container(
                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isBooked ? Colors.red[200] : Colors.green[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isBooked ? 'Booked' : 'Available',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
