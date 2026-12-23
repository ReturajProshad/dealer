import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';

enum OrderStatus { pendingApproval, inDelivery, delivered, cancelled }

typedef OrderItem = ({String name, int quantity});

/// [items] is never empty.
typedef Order = ({
  String id,
  DateTime date,
  List<OrderItem> items,
  int total,
  OrderStatus status,
});

/// Optional extras. A null [deliveryDate] means as soon as possible.
typedef OrderDetails = ({
  DateTime? deliveryDate,
  String reference,
  String note,
});

/// [shade] is an ARGB colour for the swatch, and [pack] a size like "4 L can".
typedef Product = ({String id, String name, String pack, int price, int shade});

/// Amounts are in whole taka.
class DashboardData {
  const DashboardData({
    required this.creditLimit,
    required this.outstanding,
    required this.overdue,
    required this.overdueInvoices,
    required this.recentOrders,
  });

  final int creditLimit;
  final int outstanding;

  /// The part of [outstanding] that is past its due date.
  final int overdue;
  final int overdueInvoices;

  /// Newest first.
  final List<Order> recentOrders;

  int get availableCredit => max(0, creditLimit - outstanding);
}

/// Thrown when the server can't be reached. A real repository should convert
/// its HTTP client's connection and timeout errors into this.
class NoInternetException implements Exception {
  const NoInternetException();
}

/// A rejected order, with a [message] that can be shown to the user.
class OrderException implements Exception {
  const OrderException(this.message);
  final String message;
}

abstract interface class DealerRepository {
  Future<DashboardData> fetchDashboard();
  Future<List<Product>> fetchProducts();

  /// Submits an order for approval. [quantities] maps product ids to
  /// quantities.
  Future<Order> placeOrder(Map<String, int> quantities, OrderDetails details);
}

/// Return your real implementation here to connect a backend.
final dealerRepositoryProvider = Provider.autoDispose<DealerRepository>(
  // Read once: the dashboard recreates this for each login.
  (ref) => FakeDealerRepository(
    isNewDealer: !FakeAuthRepository.isDemoDealer(ref.read(authProvider).phone),
  ),
);

/// Situations the demo can imitate, for previewing the dashboard's states.
enum DemoScenario { normal, loading, empty, offline }

/// Sample data held in memory until there is a backend.
class FakeDealerRepository implements DealerRepository {
  FakeDealerRepository({bool isNewDealer = false})
    : _data = isNewDealer ? _newDealer : _sampleData();

  DemoScenario _scenario = DemoScenario.normal;
  DashboardData _data;
  int _nextOrder = 1043;

  set scenario(DemoScenario value) {
    _scenario = value;
    if (value == DemoScenario.normal) _data = _sampleData();
    if (value == DemoScenario.empty) _data = _newDealer;
  }

  static const _products = <Product>[
    (
      id: 'p1',
      name: 'Exterior Emulsion Sky Blue',
      pack: '18 L drum',
      price: 9800,
      shade: 0xFF6EB5E0,
    ),
    (
      id: 'p2',
      name: 'Exterior Emulsion Terracotta',
      pack: '18 L drum',
      price: 10200,
      shade: 0xFFC4674A,
    ),
    (
      id: 'p3',
      name: 'Interior Emulsion Ivory White',
      pack: '18 L drum',
      price: 7600,
      shade: 0xFFFFFFF0,
    ),
    (
      id: 'p4',
      name: 'Interior Emulsion Mint Green',
      pack: '4 L can',
      price: 1850,
      shade: 0xFFA8DDB5,
    ),
    (
      id: 'p5',
      name: 'Interior Emulsion Lavender',
      pack: '4 L can',
      price: 1850,
      shade: 0xFFB9A7DB,
    ),
    (
      id: 'p6',
      name: 'Gloss Enamel Signal Red',
      pack: '4 L can',
      price: 2400,
      shade: 0xFFC1121F,
    ),
    (
      id: 'p7',
      name: 'Gloss Enamel Jet Black',
      pack: '1 L can',
      price: 620,
      shade: 0xFF1A1A1A,
    ),
    (
      id: 'p8',
      name: 'Gloss Enamel Golden Yellow',
      pack: '1 L can',
      price: 650,
      shade: 0xFFF2B705,
    ),
    (
      id: 'p9',
      name: 'Anti-Rust Primer Red Oxide',
      pack: '4 L can',
      price: 1700,
      shade: 0xFF8A3324,
    ),
    (
      id: 'p10',
      name: 'Wall Primer White',
      pack: '18 L drum',
      price: 5200,
      shade: 0xFFF5F5F5,
    ),
    (
      id: 'p11',
      name: 'Wall Putty White',
      pack: '20 kg bag',
      price: 1150,
      shade: 0xFFEDEDE8,
    ),
    (
      id: 'p12',
      name: 'Wood Varnish Clear',
      pack: '1 L can',
      price: 780,
      shade: 0xFFE8C48A,
    ),
  ];

  static const _newDealer = DashboardData(
    creditLimit: 500000,
    outstanding: 0,
    overdue: 0,
    overdueInvoices: 0,
    recentOrders: [],
  );

  static Order _order(
    int id,
    DateTime date,
    Map<String, int> cart,
    OrderStatus status,
  ) {
    final ordered = _products.where((p) => cart.containsKey(p.id));
    return (
      id: 'ORD-$id',
      date: date,
      items: [for (final p in ordered) (name: p.name, quantity: cart[p.id]!)],
      total: ordered.fold(0, (sum, p) => sum + p.price * cart[p.id]!),
      status: status,
    );
  }

  static DashboardData _sampleData() {
    final now = DateTime.now();
    Order order(int id, int daysAgo, Map<String, int> cart, OrderStatus s) =>
        _order(id, now.subtract(Duration(days: daysAgo)), cart, s);
    return DashboardData(
      creditLimit: 500000,
      outstanding: 157500,
      overdue: 42000,
      overdueInvoices: 2,
      recentOrders: [
        order(1042, 0, {'p1': 2, 'p10': 1}, OrderStatus.pendingApproval),
        order(1041, 1, {'p6': 6}, OrderStatus.inDelivery),
        order(1039, 3, {'p3': 3, 'p4': 4, 'p11': 5}, OrderStatus.delivered),
        order(1036, 6, {'p2': 4}, OrderStatus.delivered),
        order(1031, 9, {'p12': 5}, OrderStatus.cancelled),
      ],
    );
  }

  Future<void> _request() async {
    if (_scenario == DemoScenario.loading) await Completer<void>().future;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (_scenario == DemoScenario.offline) throw const NoInternetException();
  }

  @override
  Future<DashboardData> fetchDashboard() async {
    await _request();
    return _data;
  }

  @override
  Future<List<Product>> fetchProducts() async {
    await _request();
    return _products;
  }

  @override
  Future<Order> placeOrder(
    Map<String, int> quantities,
    OrderDetails details,
  ) async {
    await _request();
    final order = _order(
      _nextOrder,
      DateTime.now(),
      quantities,
      OrderStatus.pendingApproval,
    );
    if (order.total > _data.availableCredit) {
      throw const OrderException('This order is over your available credit.');
    }
    _nextOrder++;
    _data = DashboardData(
      creditLimit: _data.creditLimit,
      outstanding: _data.outstanding + order.total,
      overdue: _data.overdue,
      overdueInvoices: _data.overdueInvoices,
      recentOrders: [order, ..._data.recentOrders.take(4)],
    );
    return order;
  }
}
