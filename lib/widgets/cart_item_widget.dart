import 'package:dummy_app/models/cart_item.dart';
import 'package:flutter/material.dart';

class CartItemWidget extends StatelessWidget {
  final CartItem cartItem;
  final VoidCallback onRemove;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onRemoveAll;

  const CartItemWidget({
    super.key,
    required this.cartItem,
    required this.onRemove,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemoveAll,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(cartItem.item.name),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        onRemoveAll();
      },
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Placeholder for image section
              // You can add an Image widget here if needed
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cartItem.item.name), // Correctly accessing the name of the item
                    Text((cartItem.item.price * cartItem.quantity).toStringAsFixed(2)), // Correctly accessing the price
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: onDecrease,
                  ),
                  Text(cartItem.quantity.toString()),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: onIncrease,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
