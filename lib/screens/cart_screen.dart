import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/cart_item_widget.dart';
import '../widgets/empty_state.dart';
import '../models/cart_model.dart';
import '../screens/order_confirm_screen.dart';
import '../screens/order_detail_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  // A future to track the initial cart loading process.
  late Future<void> _loadCartFuture;

  @override
  void initState() {
    super.initState();
    // Start loading the cart as soon as the widget is created.
    // We use listen:false here because we don't need to rebuild based on this call.
    _loadCartFuture = Provider.of<CartModel>(context, listen: false).loadCart();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _loadCartFuture,
      builder: (context, snapshot) {
        // Show a loading spinner while the cart is being fetched for the first time.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Show an error message if the initial load fails.
        if (snapshot.hasError) {
          return Center(child: Text('Failed to load cart: ${snapshot.error}'));
        }

        // Once loaded, use context.watch to listen for any future changes.
        // This is the key change: context.watch rebuilds the widget when notifyListeners is called.
        final appCart = context.watch<CartModel>();

        return Column(
          children: [
            Expanded(
              child: appCart.items.isEmpty
                  ? const EmptyState(
                      icon: Icons.shopping_cart_outlined,
                      title: 'Your cart is empty',
                      message: 'Browse products to add items',
                    )
                  : ListView.builder(
                      itemCount: appCart.items.length,
                      itemBuilder: (context, index) {
                        final cartItem = appCart.items[index];
                        // Note: No more setState calls are needed. Provider handles it.
                        return CartItemWidget(
                          cartItem: cartItem,
                          onRemove: () => appCart.removeOne(cartItem.item),
                          onIncrease: () => appCart.addItem(cartItem.item),
                          onDecrease: () => appCart.removeOne(cartItem.item),
                          onRemoveAll: () => appCart.removeAll(cartItem.item),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.history),
                label: const Text('View Orders'),
                onPressed: () async {
                  final nav = Navigator.of(context);
                  // This is a placeholder for navigating to the orders list screen
                  // In a real app, you would navigate to a screen that lists past orders.
                  // For this example, we'll just show a snackbar.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Navigating to orders list...')),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            if (appCart.items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total:', style: Theme.of(context).textTheme.titleLarge),
                        Text(
                          '${appCart.totalPrice.toStringAsFixed(2)} EGP',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.lock),
                        label: const Text('Checkout'),
                        onPressed: () async {
                          final cart = context.read<CartModel>();
                          final nav = Navigator.of(context);
                          final orderId = await nav.push<String>(
                            MaterialPageRoute(builder: (_) => const ConfirmOrderScreen()),
                          );
                          if (orderId == null || !nav.mounted) return;
                          
                          await nav.push(
                            MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orderId)),
                          );

                          // THE FIX: After returning from the order flow, trigger a cart reload.
                          if (mounted) {
                            setState(() {
                              _loadCartFuture = cart.loadCart();
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}