import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/config.dart';
import '../models/cart_model.dart';

class ConfirmOrderScreen extends StatefulWidget {
  const ConfirmOrderScreen({super.key});
  @override
  State<ConfirmOrderScreen> createState() => _ConfirmOrderScreenState();
}

class _ConfirmOrderScreenState extends State<ConfirmOrderScreen> {
  final _form = GlobalKey<FormState>();
  String name = '';
  String phone = '';
  String address = '';
  bool submitting = false;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Order')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  Text('Items: ${cart.items.length}'),
                  const SizedBox(height: 8),
                  Text('Total: ${cart.totalPrice.toStringAsFixed(2)} EGP',
                      style: Theme.of(context).textTheme.titleMedium),
                  const Divider(height: 24),
                  Form(
                    key: _form,
                    child: Column(
                      children: [
                        TextFormField(
                          decoration: const InputDecoration(labelText: 'Name'),
                          onSaved: (v) => name = v?.trim() ?? '',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        TextFormField(
                          decoration: const InputDecoration(labelText: 'Phone'),
                          keyboardType: TextInputType.phone,
                          onSaved: (v) => phone = v?.trim() ?? '',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        TextFormField(
                          decoration: const InputDecoration(labelText: 'Address'),
                          onSaved: (v) => address = v?.trim() ?? '',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: submitting ? const SizedBox(
                  width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
                label: const Text('Place Order'),
                onPressed: submitting ? null : () async {
                  if (!_form.currentState!.validate()) return;
                  _form.currentState!.save();
                  setState(() => submitting = true);
                  try {
                    final api = context.read<CartModel>().apiService;
                    final payload = {
                      'items': cart.items.map((e) => e.toJson()).toList(),
                      'total': cart.totalPrice,
                      'contactInfo': {'name': name, 'phone': phone, 'address': address},
                    };
                    final resp = await api.placeOrder(payload);
                    final orderId = resp['orderId'] as String;
                    if (!mounted) return;
                    if (AppConfig.clearCartAfterOrder) {
                    cart.clearCart();
                  }
                    Navigator.of(context).pop(orderId);
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Order failed: $e')),
                    );
                  } finally {
                    if (mounted) setState(() => submitting = false);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
