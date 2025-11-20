import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddServiceView extends StatefulWidget {
  @override
  _AddServiceViewState createState() => _AddServiceViewState();
}

class _AddServiceViewState extends State<AddServiceView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _serviceNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _basePriceController = TextEditingController();
  List<Map<String, dynamic>> _categories = []; // will hold fetched {id, name}
  String? _selectedCategoryId;
  bool _isLoadingCategories = true;
  bool _showPackageSection = false;
  String? _createdServiceId;
  String? _createdServiceName;
  bool needsTimeSlot = false;
  final _durationController = TextEditingController();
  List<String> daysOfWeek = [
    'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'
  ];

  Map<String, bool> selectedDays = {};
  Map<String, TimeOfDay?> startTimes = {};
  Map<String, TimeOfDay?> endTimes = {};

  List<Map<String, TextEditingController>> _packageForms = [
    {
      'PackageName': TextEditingController(),
      'Description': TextEditingController(),
      'PkgPrice': TextEditingController(),
      'Duration': TextEditingController(),
    },
  ];

  void _pickTime(String day, {required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Color(0xFFfcfaf5),
              hourMinuteTextColor: Color(0xFF1b3a54),
              dialHandColor: Color(0xFF1b3a54),
              dialTextColor: Color(0xFF1b3a54),
              entryModeIconColor: Color(0xFF1b3a54),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Color(0xFF1b3a54),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          startTimes[day] = picked;
        } else {
          endTimes[day] = picked;
        }
      });
    }
  }


  Future<String> _generateNextServiceID() async {
    final counterRef = FirebaseFirestore.instance.collection('counters').doc('service_counter');

    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(counterRef);

      int current = snapshot.get('current') ?? 0;
      int next = current + 1;

      // Update the counter in Firestore
      transaction.update(counterRef, {'current': next});

      // Format like SV00001
      return 'SV${next.toString().padLeft(5, '0')}';
    });
  }


  Future<void> _submitService() async {
    if (_formKey.currentState!.validate()) {
      final user = FirebaseAuth.instance.currentUser;
      final String serviceID = await _generateNextServiceID();
      Map<String, List<String>> operationHours = {};

      selectedDays.forEach((day, isSelected) {
        if (isSelected && startTimes[day] != null && endTimes[day] != null) {
          final start = startTimes[day]!;
          final end = endTimes[day]!;
          operationHours[day.substring(0, 3)] = [
            "${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}",
            "${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}"
          ];
        }
      });

      if (user != null) {
        final serviceData = {
          'ServiceName': _serviceNameController.text,
          'ServiceDescription': _descriptionController.text,
          'ServiceCatID': _selectedCategoryId,
          'UserID_SP': FirebaseAuth.instance.currentUser!.uid,
          'CreatedDate': DateTime.now(),
          'AvgRate': 0.0,
          'isAvailable': true,
          'BasePrice': double.tryParse(_basePriceController.text) ?? 0.0,
          'Duration': int.tryParse(_durationController.text) ?? 60,
          'NeedsTimeSlot': needsTimeSlot,
          'OperationHours': operationHours,
        };


        if (_selectedCategoryId != 'SC005') {
          serviceData['BasePrice'] = double.tryParse(_basePriceController.text) ?? 0.0;
        }

        // Store using .doc(serviceID).set() instead of .add()
        await FirebaseFirestore.instance
            .collection('services')
            .doc(serviceID)
            .set(serviceData);

        // Replace serviceRef.id with manually generated serviceID
        if (_selectedCategoryId != 'SC005') {
          final addPkg = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('New Service Added!'),
              content: Text('Do you want to provide packages for this service?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('No'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text('Yes'),
                ),
              ],
            ),
          );

          if (addPkg == true) {
            setState(() {
              _createdServiceId = serviceID; // use the generated ID
              _createdServiceName = _serviceNameController.text;
              _showPackageSection = true;
            });
            return;
          }
        }

        Navigator.pop(context, 'service_added');
      }
    }
  }



  @override
  void initState() {
    super.initState();
    _fetchCategories();
    for (var day in daysOfWeek) {
      selectedDays[day] = false;
      startTimes[day] = null;
      endTimes[day] = null;
    }
  }

  Future<void> _fetchCategories() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('service_category').get();
      final data = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          'name': doc['ServiceCatName'],
        };
      }).toList();

      print('Categories loaded: $data');

      setState(() {
        _categories = data;
        _isLoadingCategories = false;
      });
    } catch (e) {
      print('Error loading categories: $e');
      setState(() {
        _isLoadingCategories = false; // Still allow form to load
      });
    }
  }


  Future<String> _generateNextPackageID() async {
    final snapshot = await FirebaseFirestore.instance.collection('packages').get();
    final existingIDs = snapshot.docs.map((doc) => doc.id).toList();

    int maxNumber = 0;
    for (var id in existingIDs) {
      final match = RegExp(r'PK(\d+)').firstMatch(id);
      if (match != null) {
        final num = int.parse(match.group(1)!);
        if (num > maxNumber) maxNumber = num;
      }
    }

    return 'PK${(maxNumber + 1).toString().padLeft(3, '0')}';
  }

  Future<void> _submitPackages() async {
    for (var form in _packageForms) {
      if (form['Duration']!.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please enter duration for all packages.')),
        );
        return; // stops submission until it's filled
      }
      final pkgID = await _generateNextPackageID();

      await FirebaseFirestore.instance.collection('packages').doc(pkgID).set({
        'PackageName': form['PackageName']!.text,
        'Description': form['Description']!.text,
        'PkgPrice': double.tryParse(form['PkgPrice']!.text) ?? 0.0,
        'Duration': int.tryParse(form['Duration']!.text) ?? 0,
        'ServiceID': _createdServiceId,
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Packages added successfully!')),
    );
    Navigator.pop(context, 'service_added');
  }




  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
    child: Scaffold(
      appBar: AppBar(title: Text('Add New Service')),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _serviceNameController,
                decoration: InputDecoration(
                  labelText: 'Service Name',
                  filled: true,
                  fillColor: Color(0xFFfcfaf5),
                  contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) => value!.isEmpty ? 'Enter a name' : null,
              ),
              SizedBox(height: 10),

              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description',
                  filled: true,
                  fillColor: Color(0xFFfcfaf5),
                  contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) => value!.isEmpty ? 'Enter description' : null,
              ),
              SizedBox(height: 10),

              (_isLoadingCategories
                  ? Center(child: CircularProgressIndicator())
                  : DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                hint: Text('Select Category'),
                items: _categories.map((cat) {
                  return DropdownMenuItem<String>(
                    value: cat['id'] as String,
                    child: Text(cat['name'] as String),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedCategoryId = val),
                validator: (val) => val == null ? 'Pick a category' : null,
              )
              ),
              if (_selectedCategoryId != null && _selectedCategoryId != 'SC005') ...[

                TextFormField(
                  controller: _basePriceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Base Price (RM)',
                    filled: true,
                    fillColor: Color(0xFFfcfaf5),
                    contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter base price';
                    }
                    return null;
                  },
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('📅 Operation Hours', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ...daysOfWeek.map((day) => Row(
                      children: [
                        Checkbox(
                          value: selectedDays[day],
                          onChanged: (val) {
                            setState(() {
                              selectedDays[day] = val!;
                            });
                          },
                        ),
                        Text(day),
                        if (selectedDays[day]!) ...[
                          SizedBox(width: 10),
                          TextButton.icon(
                            icon: Icon(Icons.access_time, color: Color(0xFF1b3a54)),
                            label: Text(
                              startTimes[day] == null ? 'Start' : startTimes[day]!.format(context),
                              style: TextStyle(color: Color(0xFF1b3a54)),
                            ),
                            onPressed: () => _pickTime(day, isStart: true),
                          ),
                          Text('to'),
                          TextButton.icon(
                            icon: Icon(Icons.access_time, color: Color(0xFF1b3a54)),
                            label: Text(
                              endTimes[day] == null ? 'End' : endTimes[day]!.format(context),
                              style: TextStyle(color: Color(0xFF1b3a54)),
                            ),
                            onPressed: () => _pickTime(day, isStart: false),
                          ),
                        ],
                      ],
                    )),
                  ],
                ),


                SizedBox(height: 10),

                CheckboxListTile(
                  title: Text("Does this service require time booking?"),
                  value: needsTimeSlot,
                  onChanged: (val) {
                    setState(() {
                      needsTimeSlot = val!;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                TextField(
                  controller: _durationController,
                  decoration: InputDecoration(
                    labelText: 'Minimum Service Duration (mins)',
                    filled: true,
                    fillColor: Color(0xFFfcfaf5),
                    contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                )
              ],
              SizedBox(height: 20),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF1b3a54),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                onPressed: _submitService,
                child: Text('Submit'),
              ),

              if (_showPackageSection) ...[
                SizedBox(height: 20),
                Text('Add Package(s) for $_createdServiceName',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: _packageForms.length,
                  itemBuilder: (context, index) {
                    final form = _packageForms[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: form['PackageName'],
                          decoration: InputDecoration(
                            labelText: 'Package Name',
                            filled: true,
                            fillColor: Color(0xFFfcfaf5),
                            contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),

                        SizedBox(height: 10),

                        TextFormField(
                          controller: form['Description'],
                          decoration: InputDecoration(
                            labelText: 'Package Description',
                            filled: true,
                            fillColor: Color(0xFFfcfaf5),
                            contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),

                        SizedBox(height: 10),

                        TextFormField(
                          controller: form['PkgPrice'],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Package Price (RM)',
                            filled: true,
                            fillColor: Color(0xFFfcfaf5),
                            contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),

                        SizedBox(height: 10),

                        TextFormField(
                          controller: form['Duration'],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Package Duration (minutes)',
                            filled: true,
                            fillColor: Color(0xFFfcfaf5),
                            contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 1.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFF1b3a54), width: 2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        Divider(thickness: 1),
                      ],
                    );
                  },
                ),
                SizedBox(height: 10),
                ElevatedButton.icon(
                  icon: Icon(Icons.add, color: Color(0xFFfcfaf5)),
                  label: Text('Add Another Package'),
                  onPressed: () {
                    setState(() {
                      _packageForms.add({
                        'PackageName': TextEditingController(),
                        'Description': TextEditingController(),
                        'PkgPrice': TextEditingController(),
                        'Duration': TextEditingController(),
                      });
                    });
                  },
                ),
                SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: Text('Finish Adding Packages'),
                  onPressed: _submitPackages,
                ),
              ]


            ],
          ),
        ),
      ),
    ),
    ),
    );
  }
}
