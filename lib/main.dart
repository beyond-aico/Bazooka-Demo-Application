import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'providers/assistant_provider.dart';
import 'services/assistant_service.dart';
import 'services/tts_service.dart';

import 'firebase_options.dart';
import 'models/cart_model.dart';
import 'providers/category_provider.dart';
import 'screens/cart_screen.dart';
import 'screens/product_grid_screen.dart';
import 'services/rest_api_service.dart';
import 'providers/menu_provider.dart'; // Import the new provider


/// App entry: initializes Firebase (for the dummy backend),
/// wires Providers, and renders a 2-tab shell (Browse / Cart).
/// firebase emulators:start --import=./emulator-data --export-on-exit

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Initialize the TTS service on app startup.
  await TtsService.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Swap implementations here if you later change your backend.
    final RestApiService api = RestApiService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MenuProvider(api)),
        ChangeNotifierProvider(create: (_) => CartModel(apiService: api)),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => AssistantProvider(AssistantService()),
    ),

      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Bazooka Dummy App',
        theme: ThemeData(
          colorSchemeSeed: Colors.redAccent,
          useMaterial3: true,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        home: const _RootShell(),
      ),
    );
  }
}

class _RootShell extends StatefulWidget {
  const _RootShell();
  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  final _pages = const [
    ProductGridScreen(), // Browse & filter products (no assistant)
    CartScreen(),        // Cart page
  ];

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationProvider>();
    final isCart = nav.currentIndex == 1;
    final title = isCart
        ? 'Your Cart'
        : (nav.selectedCategory ?? 'All Products');

return Scaffold(
  appBar: AppBar(
    title: Text(title),
    centerTitle: true,
actions: [
  if (!isCart)
    Padding(
      padding: const EdgeInsets.only(right: 8),
      child: _CartCountChip(
        onTap: () => nav.setIndex(1), // jump to Cart tab
      ),
    ),
  if (!isCart)
    IconButton(
      tooltip: 'Clear category',
      onPressed: () => nav.setCategory('All Products'),
      icon: const Icon(Icons.clear_all),
    ),
],
  ),
  body: IndexedStack(index: nav.currentIndex, children: _pages),
  bottomNavigationBar: NavigationBar(
    selectedIndex: nav.currentIndex,
    onDestinationSelected: nav.setIndex,
    destinations: const [
      NavigationDestination(icon: Icon(Icons.grid_view), label: 'Browse'),
      NavigationDestination(icon: Icon(Icons.shopping_cart), label: 'Cart'),
    ],
  ),
);
  }
}

class _CartCountChip extends StatelessWidget {
  final VoidCallback onTap;
  const _CartCountChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart, size: 18),
              const SizedBox(width: 6),
              // Only this sub-tree listens to cart changes
              Selector<CartModel, int>(
                selector: (_, cart) => cart.items.fold<int>(0, (s, e) => s + e.quantity),
                builder: (_, count, __) => Text(
                  '$count',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}