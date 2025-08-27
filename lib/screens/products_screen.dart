import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/widgets/networkPopup.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class ProductsScreen extends StatefulWidget {
  @override
  _ProductsScreenState createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String searchQuery = "";
  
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim();
                });
              },
             decoration: InputDecoration(
                labelText: 'Search Product',                
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .where('name', isGreaterThanOrEqualTo: searchQuery)
                  .where('name', isLessThanOrEqualTo: searchQuery + '\uf8ff')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('No items found.'));
                }

                final products = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                      return Card(
                        margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                        color: Colors.green.shade50,  // Light green background
                        shadowColor: Colors.green.shade800,  // Green shadow
                        elevation: 4,  // Slight elevation for card
                      child: ListTile(
                        title: Text(product['name'],
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Qty: ${product['quantity']}'),
                            Text('Price: ₹${product['price']}'),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.edit, color: Colors.green.shade800),
                              onPressed: () => _showEditProductDialog(product),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteProduct(product.id),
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
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProductDialog,
        backgroundColor: Colors.green.shade800,
        child: Icon(Icons.add,color: Colors.white,),
      ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Search Foods'),
          content: TextField(
            onChanged: (value) {
              setState(() {
                searchQuery = value.trim();
              });
            },
            decoration: InputDecoration(
              labelText: 'Enter food name',
              suffixIcon: Icon(Icons.search),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showAddProductDialog() {
    showDialog(
      context: context,
      builder: (context) => AddOrEditProductDialog(),
    );
  }

  void _showEditProductDialog(QueryDocumentSnapshot product) {
    showDialog(
      context: context,
      builder: (context) => AddOrEditProductDialog(product: product),
    );
  }

    Future<void> _deleteProduct(String productId) async {
    try {
      await FirebaseFirestore.instance.collection('products').doc(productId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Item deleted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting product: $e')),
      );
    }
  }
}

class AddOrEditProductDialog extends StatefulWidget {
  final QueryDocumentSnapshot? product;

  AddOrEditProductDialog({this.product});

  @override
  _AddOrEditProductDialogState createState() => _AddOrEditProductDialogState();
}

class _AddOrEditProductDialogState extends State<AddOrEditProductDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _nameController.text = widget.product!['name'];
      _quantityController.text = widget.product!['quantity'].toString();
      _priceController.text = widget.product!['price'].toString();
    } else {
      _quantityController.text = '1'; // Set default quantity to 1
    }
  }

  Future<void> _saveProduct() async {
    final String name = _nameController.text.trim();
    final String quantityText = _quantityController.text.trim();
    final String priceText = _priceController.text.trim();

    if (name.isEmpty || quantityText.isEmpty || priceText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    final int? quantity = int.tryParse(quantityText);
    final double? price = double.tryParse(priceText);
    if (quantity == null || price == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid quantity or price')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (widget.product == null) {
        await FirebaseFirestore.instance.collection('products').add({
          'name': name,
          'quantity': quantity,
          'price': price,
          'timestamp': FieldValue.serverTimestamp(),
        });
      } else {
        await FirebaseFirestore.instance
            .collection('products')
            .doc(widget.product!.id)
            .update({
          'name': name,
          'quantity': quantity,
          'price': price,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving product: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'Add Item' : 'Edit Item'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: 'Item Name'),
              onChanged: (value) {
                if (value.isNotEmpty) {
                  final capitalized = value[0].toUpperCase() + value.substring(1);
                  if (capitalized != value) {
                    _nameController.value = TextEditingValue(
                      text: capitalized,
                      selection: TextSelection.collapsed(offset: capitalized.length),
                    );
                  }
                }
              },
            ),
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Quantity'),
            ),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Price'),
            ),
          
          ],
        ),
      ),
      actions: [
        if (_isLoading)
          Center(child: CircularProgressIndicator())
        else ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel', style: TextStyle(color: Colors.black)),
          ),
          ElevatedButton(
            onPressed: _saveProduct,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade800),
            child: Text('Save', style: TextStyle(color: Colors.white),),
          ),
        ],
      ],
    );
  }
}
