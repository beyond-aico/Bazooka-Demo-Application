// lib/screens/product_grid_screen.dart
import 'package:dummy_app/ai_assistant/pro_input_bar.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import '../providers/assistant_provider.dart';
import '../providers/category_provider.dart';
import '../models/cart_model.dart';
import '../models/product.dart';
import '../widgets/item_card.dart';
import '../widgets/health_banner.dart';
import '../providers/menu_provider.dart';
import '../widgets/retry_panel.dart';

class ProductGridScreen extends StatefulWidget {
  const ProductGridScreen({super.key});
  @override
  State<ProductGridScreen> createState() => _ProductGridScreenState();
}

class _ProductGridScreenState extends State<ProductGridScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _itemKeys = {};

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationProvider>();

    final highlightedId = context.watch<AssistantProvider>().highlightedItemId;
    if (highlightedId != null && _itemKeys.containsKey(highlightedId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _itemKeys[highlightedId]?.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            alignment: 0.1,
          );
        }
      });
    }

    return Consumer<MenuProvider>(
      builder: (context, menu, child) {
        if (menu.status == MenuStatus.loading || menu.status == MenuStatus.initial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (menu.status == MenuStatus.error) {
          return RetryPanel(
            message: 'Failed to load menu: ${menu.error}',
            onRetry: menu.fetchMenuAndCategories,
          );
        }

        final selectedCategory = nav.selectedCategory ?? 'All Products';
        final List<Product> items = (selectedCategory == 'All Products')
            ? menu.allProducts
            : menu.allProducts.where((p) => p.section == selectedCategory).toList();

        return Scaffold(
          resizeToAvoidBottomInset: true, 
          body: Column(
            children: [
              const HealthBanner(),
              const Divider(height: 1),
              CategoryChips(
                categories: ['All Products', ...menu.categories],
                selected: selectedCategory,
                onSelected: nav.setCategory,
              ),
              Expanded(
                child: items.isEmpty
                    ? const Center(child: Text('No products found'))
                    : GridView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.78,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final Product item = items[i];
                          _itemKeys.putIfAbsent(item.id, () => GlobalKey());
                          return ItemCard(
                            key: _itemKeys[item.id],
                            item: item,
                            isHighlighted: item.id == highlightedId,
                            onAddToCart: () async {
                              await context.read<CartModel>().addItem(item);
                              final messenger = ScaffoldMessenger.of(context);
                              messenger.hideCurrentSnackBar();
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Added to cart'),
                                  duration: Duration(milliseconds: 900),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
              // SWAP IN THE NEW WIDGET
                ProInputBar(
                onSendMessage: (text) => _sendAssistantMessage(context, text),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendAssistantMessage(BuildContext context, String text) async {
    if (text.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AssistantProvider>().ask(context, text.trim());
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Assistant error: $e'), behavior: SnackBarBehavior.floating),
      );
    }
  }
}

// CategoryChips remains unchanged
class CategoryChips extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;

  const CategoryChips({
    required this.categories,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          for (final c in categories)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c),
                selected: selected == c,
                onSelected: (_) => onSelected(c),
              ),
            ),
        ],
      ),
    );
  }
}