import 'dart:async';

import 'package:demo2/screens/PrinterSetupScreen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:uuid/uuid.dart';
import '/widgets/networkPopup.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:intl/intl.dart';

class BillingScreen extends StatefulWidget {
  @override
  _BillingScreenState createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final List<Map<String, dynamic>> _selectedProducts = [];
  final TextEditingController _searchController = TextEditingController();
  double _totalAmount = 0.0;
  final BlueThermalPrinter _printer = BlueThermalPrinter.instance;
  
  late StreamSubscription _listener;

  @override
  void initState() {
    super.initState();
    _checkPrinterConnection();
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

  bool _isPrinterConnected = false;

  Future<void> _checkPrinterConnection() async {
    final isConnected = await _printer.isConnected;
    setState(() {
      _isPrinterConnected = isConnected ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(            
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search Product',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(25))
                ),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {}); // Trigger UI update
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('No products available.'));
                }

                final products = snapshot.data!.docs;
                final searchQuery = _searchController.text.toLowerCase();

                final filteredProducts = products.where((product) {
                  final productData = product.data() as Map<String, dynamic>;
                  final name = productData['name'].toLowerCase();
                  return name.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    final productData = product.data() as Map<String, dynamic>;

                    return Card(
                      elevation: 2,
                      child: ListTile(
                        title: Text(productData['name'],style: TextStyle(fontWeight: FontWeight.w500),),                        
                        subtitle: Text(
                          'Price: ₹${productData['price']} | Qty: ${productData['quantity']}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.remove),
                              onPressed: () => _updateQuantity(product.id, productData, -1),
                            ),
                            Text(_getProductQuantity(product.id).toString(),style: TextStyle(fontSize: 15),),
                            IconButton(
                              icon: Icon(Icons.add),
                              onPressed: () => _updateQuantity(product.id, productData, 1),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Divider(),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [              
                  if (_selectedProducts.isEmpty)
                    Center(child: Text('* No products selected.',style: TextStyle(color: Colors.red),))
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: _selectedProducts.length,
                        itemBuilder: (context, index) {
                          final product = _selectedProducts[index];
                          return ListTile(
                            title: Text(
                              product['name'],
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              'Price: ₹${product['price']} x ${product['quantity']}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '₹${(product['price'] * product['quantity']).toStringAsFixed(2)}',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  onPressed: () {
                                    setState(() {
                                      _totalAmount -= product['price'] * product['quantity'];
                                      _selectedProducts.removeAt(index);
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  SizedBox(height: 5),
                  Center(
                    child: Text(
                      'Total Amount: ₹${_totalAmount.toStringAsFixed(2)}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  SizedBox(height: 5),
                  Center(
                    child: ElevatedButton(
                      onPressed: _completeInvoice,
                      style: ElevatedButton.styleFrom(
                        foregroundColor: Colors.white, 
                        backgroundColor: Colors.green.shade800, // Set text color to white
                        textStyle: TextStyle(
                          fontWeight: FontWeight.w400, // Make text bold
                          fontSize: 16, // Optional: Adjust font size
                        ),
                      ),
                      child: Text('Generate Bill'),
                    ),
                  ),                  
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _getProductQuantity(String productId) {
    final product = _selectedProducts.firstWhere(
      (p) => p['id'] == productId,
      orElse: () => {'quantity': 0},
    );
    return product['quantity'];
  }

  void _updateQuantity(String id, Map<String, dynamic> productData, int change) {
    setState(() {
      final existingProduct = _selectedProducts.firstWhere(
        (p) => p['id'] == id,
        orElse: () => {},
      );

      if (existingProduct.isEmpty) {
        if (change > 0) {
          _selectedProducts.add({
            'id': id,
            'name': productData['name'],
            'price': productData['price'],
            'quantity': 1,
          });
          _totalAmount += productData['price'];
        }
      } else {
        if (existingProduct['quantity'] + change <= 0) {
          _selectedProducts.removeWhere((p) => p['id'] == id);
          _totalAmount -= existingProduct['price'] * existingProduct['quantity'];
        } else {
          existingProduct['quantity'] += change;
          _totalAmount += productData['price'] * change;
        }
      }
    });
  }

  Future<void> _completeInvoice() async {
    if (_selectedProducts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No products selected!')),
      );
      return;
    }

    final isConnected = await _printer.isConnected ?? false;

    if (!isConnected) {
      // Navigate to the Printer Setup Screen
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PrinterSetupScreen()),
      );
      return;
    }

    try {
      final String billNumber = 'BILL-${Uuid().v4().substring(0, 5)}';

      final invoiceData = {
        'billNumber': billNumber,
        'products': _selectedProducts,
        'totalAmount': _totalAmount,
        'timestamp': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('invoices').add(invoiceData);

      try {
        await _printInvoice(billNumber);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invoice generated and printed!')),
        );
      } catch (printError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invoice saved but printing failed: $printError')),
        );
      }

      setState(() {
        _selectedProducts.clear();
        _totalAmount = 0.0;
      });
    } catch (firestoreError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save invoice: $firestoreError')),
      );
    }
  }

  Future<void> _printInvoice(String billNumber) async {
    final isConnected = await _printer.isConnected;

    if (isConnected == null || !isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Printer not connected!')),
      );
      return;
    }

    // Get the current date and time
    final now = DateTime.now();
    final formattedDate = DateFormat('dd-MM-yyyy').format(now);
    final formattedTime = DateFormat('hh:mm a').format(now);

    final printData = StringBuffer();

    // Start writing the bill content
    printData.writeln('Manchatti Unavagam');
    printData.writeln('Manachanallur, Trichy');
    printData.writeln('Mobile: 78457 84230'); 
    printData.writeln('--------------------------------');
    printData.writeln('Date: $formattedDate   $formattedTime'); 
    printData.writeln('Bill No: $billNumber');
    printData.writeln('--------------------------------');
    _selectedProducts.forEach((product) {
      final line = '${product['name']}  ${product['price']} x ${product['quantity']} = ${(product['price'] * product['quantity']).toStringAsFixed(2)}';
      printData.writeln(line);
    });
    printData.writeln('--------------------------------');
    printData.writeln('Total: ${_totalAmount.toStringAsFixed(2)}');
    printData.writeln('--------------------------------');
    printData.writeln('Thank you!');

    await _printer.write(printData.toString());
  }
}
