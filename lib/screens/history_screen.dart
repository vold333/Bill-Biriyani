import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '/widgets/networkPopup.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class HistoryScreen extends StatefulWidget {
  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime? selectedDate;

  late StreamSubscription _listener;

  @override
  void initState() {
    super.initState();
    _listener = InternetConnection().onStatusChange.listen((status) {
      if (status == InternetStatus.disconnected) {
        showAwesomeSnackBar(
          context: context,
          title: 'No Internet',
          message: 'Please check your internet connection!',
          contentType: ContentType.help,
        );
      } else if (status == InternetStatus.connected) {
        removeSnackBar();
      }
    });
  }

  @override
  void dispose() {
    _listener.cancel();
    removeSnackBar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bill History'),
        actions: [
          IconButton(
            icon: Icon(Icons.calendar_month),
            onPressed: () async {
              final pickedDate = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              );
              if (pickedDate != null) {
                setState(() {
                  selectedDate = pickedDate;
                });
              }
            },
          ),
          if (selectedDate != null)
            IconButton(
              icon: Icon(Icons.close_outlined),
              onPressed: () {
                setState(() {
                  selectedDate = null; // Clear the selected date
                });
              },
            ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('invoices')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text('No bill history available.'));
          }

          // Filter invoices
          final filteredInvoices = _filterInvoices(snapshot.data!.docs);
          final groupedInvoices = _groupInvoicesByDay(filteredInvoices);

          if (groupedInvoices.isEmpty) {
            return Center(child: Text('No bill history available for the selected date.'));
          }

          return ListView.builder(
            itemCount: groupedInvoices.keys.length,
            itemBuilder: (context, index) {
              final day = groupedInvoices.keys.elementAt(index);
              final invoices = groupedInvoices[day]!;

              // Calculate total earnings
              final totalEarnings = invoices.fold<double>(
                0.0,
                (sum, invoice) => sum + (invoice['totalAmount'] ?? 0),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    color: Colors.green[100],
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              day,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Bill count: ${invoices.length}',
                              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                            ),
                          ],
                        ),
                        Text(
                          'Total: ₹${totalEarnings.toStringAsFixed(2)}',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  ...invoices.map((invoice) => Card(
                        margin: EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                        child: ListTile(
                          title: Text('Bill No: ${invoice['billNumber']}'),
                          subtitle: Text('Amount: ₹${invoice['totalAmount']}'),
                          trailing: Text(
                            _formatTo12HourTime(invoice['timestamp']),
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          onTap: () => showInvoiceDetails(context, invoice),
                        ),
                      )),
                  Divider(),
                ],
              );
            },
          );
        },
      ),
    );
  }

  List<QueryDocumentSnapshot> _filterInvoices(List<QueryDocumentSnapshot> docs) {
    if (selectedDate != null) {
      return docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final timestamp = data['timestamp'] as Timestamp;
        final docDate = DateTime.fromMillisecondsSinceEpoch(timestamp.millisecondsSinceEpoch);
        return DateFormat('yyyy-MM-dd').format(docDate) ==
            DateFormat('yyyy-MM-dd').format(selectedDate!);
      }).toList();
    } else {
      final now = DateTime.now();
      final yesterday = now.subtract(Duration(days: 1));

      return docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final timestamp = data['timestamp'] as Timestamp;
        final docDate = DateTime.fromMillisecondsSinceEpoch(timestamp.millisecondsSinceEpoch);
        final formattedDate = DateFormat('yyyy-MM-dd').format(docDate);
        return formattedDate == DateFormat('yyyy-MM-dd').format(now) ||
            formattedDate == DateFormat('yyyy-MM-dd').format(yesterday);
      }).toList();
    }
  }

  Map<String, List<Map<String, dynamic>>> _groupInvoicesByDay(List<QueryDocumentSnapshot> docs) {
    final Map<String, List<Map<String, dynamic>>> groupedInvoices = {};
    final now = DateTime.now();

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final timestamp = data['timestamp'] as Timestamp;
      final date = DateTime.fromMillisecondsSinceEpoch(timestamp.millisecondsSinceEpoch);

      String day;
      if (DateFormat('yyyy-MM-dd').format(date) == DateFormat('yyyy-MM-dd').format(now)) {
        day = 'Today';
      } else if (DateFormat('yyyy-MM-dd').format(date) ==
          DateFormat('yyyy-MM-dd').format(now.subtract(Duration(days: 1)))) {
        day = 'Yesterday';
      } else {
        day = DateFormat('dd-MM-yyyy').format(date);
      }

      if (!groupedInvoices.containsKey(day)) {
        groupedInvoices[day] = [];
      }
      groupedInvoices[day]!.add(data);
    }

    return groupedInvoices;
  }

  String _formatTo12HourTime(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';
    final dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp.millisecondsSinceEpoch);
    return DateFormat('hh:mm a').format(dateTime); // Converts to 12-hour format
  }

  void showInvoiceDetails(BuildContext context, Map<String, dynamic> invoice) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          'Bill Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bill Number: ${invoice['billNumber']}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Date: ${DateFormat('dd-MM-yyyy').format(DateTime.fromMillisecondsSinceEpoch(invoice['timestamp'].millisecondsSinceEpoch))}',
                style: TextStyle(fontSize: 14),
              ),
              Text(
                'Time: ${_formatTo12HourTime(invoice['timestamp'])}',
                style: TextStyle(fontSize: 14),
              ),
              SizedBox(height: 16),
              Divider(),
              Text(
                'Items:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              ...invoice['products'].map<Widget>((product) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${product['name']}',
                          style: TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          '₹${product['price']} x ${product['quantity']}',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          '₹${(product['price'] * product['quantity']).toStringAsFixed(2)}',
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              Divider(),
              SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Total Amount: ₹${invoice['totalAmount'].toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              backgroundColor: Colors.green.shade800, // Button background color
              foregroundColor: Colors.white, // Text color
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), // Optional padding
            ),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }
}
