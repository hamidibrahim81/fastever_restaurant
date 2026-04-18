import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MenuScreen extends StatelessWidget {
  final String restaurantId;
  const MenuScreen({super.key, required this.restaurantId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Manage Menu"),
          bottom: const TabBar(
            tabs: [Tab(text: "Stock"), Tab(text: "Add Item")],
          ),
        ),
        body: TabBarView(
          children: [
            _StockTab(restaurantId: restaurantId),
            _AddItemTab(restaurantId: restaurantId),
          ],
        ),
      ),
    );
  }
}

class _StockTab extends StatelessWidget {
  final String restaurantId;
  const _StockTab({required this.restaurantId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurantId)
          .collection('menu')
          .orderBy('stock', descending: false) // Show stock-out first
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var docs = snapshot.data!.docs;

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            return ListTile(
              title: Text(data['name']),
              subtitle: Text("Current Stock: ${data['stock']}"),
              trailing: SizedBox(
                width: 100,
                child: TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: "Update"),
                  onSubmitted: (val) {
                    docs[index].reference.update({'stock': int.parse(val)});
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AddItemTab extends StatefulWidget {
  final String restaurantId;
  const _AddItemTab({required this.restaurantId});

  @override
  State<_AddItemTab> createState() => _AddItemTabState();
}

class _AddItemTabState extends State<_AddItemTab> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();

  void _addItem() {
    FirebaseFirestore.instance
        .collection('restaurants')
        .doc(widget.restaurantId)
        .collection('menu')
        .add({
          'name': _nameController.text,
          'price': int.parse(_priceController.text),
          'stock': int.parse(_stockController.text),
          'available': true,
          'createdAt': FieldValue.serverTimestamp(),
          'imageUrl': "", // Add logic for image upload if needed
          'isVeg': false,
          'tags': [],
        });
    _nameController.clear();
    _priceController.clear();
    _stockController.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Item Added!")));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          TextField(controller: _nameController, decoration: const InputDecoration(labelText: "Item Name")),
          TextField(controller: _priceController, decoration: const InputDecoration(labelText: "Price"), keyboardType: TextInputType.number),
          TextField(controller: _stockController, decoration: const InputDecoration(labelText: "Initial Stock"), keyboardType: TextInputType.number),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _addItem, child: const Text("Save Item"))
        ],
      ),
    );
  }
}