import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_model.dart';
import 'order_detail_screen.dart';

class OrdersListScreen extends StatefulWidget {
  const OrdersListScreen({super.key});

  @override
  State<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends State<OrdersListScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<CartModel>().apiService.listOrders(limit: 30);
  }

  DateTime? _parseTs(dynamic ts) {
    // Firestore Timestamp from Admin SDK often serializes as {_seconds, _nanoseconds}
    if (ts is Map && ts['_seconds'] is num) {
      final ms = (ts['_seconds'] as num).toInt() * 1000;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    if (ts is String) return DateTime.tryParse(ts);
    return null;
  }

  String _fmt(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
           '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Failed: ${snap.error}'));
          }
          final orders = snap.data ?? const [];
          if (orders.isEmpty) {
            return const Center(child: Text('No orders yet'));
          }

          return ListView.separated(
            itemCount: orders.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final o = orders[i];
              final id = (o['id'] ?? '').toString();
              final status = (o['status'] ?? 'UNKNOWN').toString();
              final total = ((o['total'] ?? 0) as num).toDouble();
              final createdAt = _parseTs(o['createdAt']);
              final nav = Navigator.of(context); // capture before async

              return ListTile(
                leading: const Icon(Icons.receipt_long),
                title: Text('Order #${id.isNotEmpty ? id.substring(0, 6) : '-'}'),
                subtitle: Text('Status: $status  •  ${_fmt(createdAt)}'),
                trailing: Text('${total.toStringAsFixed(2)} EGP',
                    style: Theme.of(context).textTheme.titleMedium),
                onTap: () async {
                  await nav.push(MaterialPageRoute(
                    builder: (_) => OrderDetailScreen(orderId: id),
                  ));
                },
              );
            },
          );
        },
      ),
    );
  }
}
