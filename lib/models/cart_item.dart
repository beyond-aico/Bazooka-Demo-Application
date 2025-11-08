import 'product.dart';

class CartItem {
  final Product item;
  int quantity;

  CartItem({required this.item,  this.quantity = 1 });

  /// JSON → CartItem (used for order detail page)
  /// Accepts shape: { "item": { ...productFields... }, "quantity": N }
  factory CartItem.fromJson(Map<String, dynamic> json) {
    final itemMap = Map<String, dynamic>.from(json['item'] ?? {});
    final id = (itemMap['id'] ?? '').toString();

    // Product.fromJson in your app expects a map and an id string.
    final product = Product.fromJson(itemMap, id);

    final qRaw = json['quantity'];
    final q = (qRaw is num) ? qRaw.toInt() : 1;

    return CartItem(item: product, quantity: q);
  }

  /// CartItem → JSON (used when syncing cart / placing orders)
  /// We serialize the product in the same “menu sync” shape your backend uses.
  Map<String, dynamic> toJson() {
    return {
      'item': {
        'id': item.id,
        'title': item.name,
        'description': item.description,
        'price': item.price,
        'category': item.section,
        'imageUrl1': item.imageUrl,
      },
      'quantity': quantity,
    };
  }

  double get totalPrice => item.price * quantity;
}