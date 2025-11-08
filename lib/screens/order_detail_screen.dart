import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_item.dart';
import '../models/cart_model.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    final api = context.read<CartModel>().apiService;
    _future = api.getOrder(widget.orderId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.orderId.substring(0, 6)}')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Failed: ${snap.error}'));
          }
          final data = snap.data!;
          final status = (data['status'] ?? 'UNKNOWN').toString();
          final total = (data['total'] ?? 0).toDouble();
          final itemsRaw = (data['items'] as List?) ?? const [];
          final items = itemsRaw.map((m) => CartItem.fromJson(Map<String, dynamic>.from(m))).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Status: $status', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('Total: ${total.toStringAsFixed(2)} EGP'),
              const Divider(height: 24),
              Text('Items', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final ci in items)
                ListTile(
                  title: Text(ci.item.name),
                  subtitle: Text(ci.item.section),
                  trailing: Text('x${ci.quantity}  •  ${ci.item.price.toStringAsFixed(0)}'),
                ),
            ],
          );
        },
      ),
    );
  }
}
