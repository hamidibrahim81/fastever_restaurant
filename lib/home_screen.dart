import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:flutter_background_service/flutter_background_service.dart'; // Added for background stop
import 'order_alarm_service.dart'; // Import to access stopAlarm

class HomeScreen extends StatelessWidget {
  final String restaurantId;
  const HomeScreen({super.key, required this.restaurantId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Orders Dashboard"),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Pending"),
              Tab(text: "Preparing"),
              Tab(text: "Delivery"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrderList(
              restaurantId: restaurantId,
              status: "pending",
              buttonText: "Accept",
              nextStatus: "accepted",
            ),
            _OrderList(
              restaurantId: restaurantId,
              status: "accepted",
              buttonText: "Ready",
              nextStatus: "ready",
            ),
            _OrderList(
              restaurantId: restaurantId,
              status: "ready",
              buttonText: "Out",
              nextStatus: "out_for_delivery",
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderList extends StatefulWidget {
  final String restaurantId;
  final dynamic status;
  final String buttonText;
  final String nextStatus;

  const _OrderList({
    required this.restaurantId,
    required this.status,
    required this.buttonText,
    required this.nextStatus,
  });

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList> {
  // 🔥 FIREBASE LISTENER TO STOP ALARM ON STATUS CHANGE
  @override
  void initState() {
    super.initState();
    _initStatusListener();
  }

  void _initStatusListener() {
    // Listener for restaurant_orders
    FirebaseFirestore.instance
        .collection('restaurant_orders')
        .where('restaurantId', isEqualTo: widget.restaurantId)
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.doc.data()?['status'] == 'accepted') {
          OrderAlarmService.stopAlarm();
          FlutterBackgroundService().invoke("stopAlarm");
        }
      }
    });

    // Listener for order_status
    FirebaseFirestore.instance
        .collection('order_status')
        .where('restaurantId', isEqualTo: widget.restaurantId)
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.doc.data()?['status'] == 'accepted') {
          OrderAlarmService.stopAlarm();
          FlutterBackgroundService().invoke("stopAlarm");
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    Query query = FirebaseFirestore.instance
        .collection('restaurant_orders')
        .where('restaurantId', isEqualTo: widget.restaurantId);

    if (widget.status is List) {
      query = query.where('status', whereIn: widget.status);
    } else {
      query = query.where('status', isEqualTo: widget.status);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        var docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(child: Text("No orders found"));
        }

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            var items = data['items'] as List;

            return Card(
              margin: const EdgeInsets.all(10),
              color: Colors.white.withOpacity(0.05),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Order ID: ${data['orderId']}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orangeAccent,
                      ),
                    ),
                    const Divider(color: Colors.white24),
                    ...items.map((item) => Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.orangeAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.orangeAccent.withOpacity(0.4)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                item['name'],
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.greenAccent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "x${item['quantity']}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                    const SizedBox(height: 10),
                    StreamBuilder<int>(
                      stream: Stream.periodic(const Duration(seconds: 1), (x) => x),
                      builder: (context, snapshot) {
                        final timestamp = data['timestamp'] as Timestamp?;
                        if (timestamp == null) return const Text("Time: --");

                        final now = DateTime.now();
                        final orderTime = timestamp.toDate();
                        final diff = now.difference(orderTime);

                        final minutes = diff.inMinutes;
                        final seconds = diff.inSeconds % 60;

                        return Text(
                          "Running Time: ${minutes}m ${seconds}s",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: minutes > 10 ? Colors.redAccent : Colors.greenAccent,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.greenAccent,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () async {
                          // 🔥 STOP ALARM GLOBALLY (UI + BACKGROUND)
                          OrderAlarmService.stopAlarm();
                          FlutterBackgroundService().invoke("stopAlarm");

                          final docReference = docs[index].reference;
                          final masterOrderId = data['masterOrderId'] ?? data['orderId'];

                          await docReference.update({
                            'status': widget.nextStatus,
                            'lastUpdated': FieldValue.serverTimestamp(),
                          });

                          final statusQuery = await FirebaseFirestore.instance
                              .collection('order_status')
                              .where('orderId', isEqualTo: masterOrderId)
                              .limit(1)
                              .get();

                          if (statusQuery.docs.isNotEmpty) {
                            await statusQuery.docs.first.reference.update({
                              'status': widget.nextStatus,
                              'restaurantId': widget.restaurantId,
                              'timestamp': FieldValue.serverTimestamp(),
                            });
                          }
                        },
                        child: Text(widget.buttonText),
                      ),
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}