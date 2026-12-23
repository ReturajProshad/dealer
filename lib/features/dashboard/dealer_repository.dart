import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum OrderStatus { pending, confirmed, shipped, delivered, cancelled }

typedef Order = ({
  String id,
  DateTime date,
  int itemCount,
  int total,
  OrderStatus status,
});

typedef Product = ({String id, String name, String unit, int price});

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

  /// [quantities] maps product ids to quantities.
  Future<Order> placeOrder(Map<String, int> quantities);
}

/// Return your real implementation here to connect a backend.
final dealerRepositoryProvider = Provider.autoDispose<DealerRepository>(
  (ref) => FakeDealerRepository(),
);

/// Situations the demo can imitate, for previewing the dashboard's states.
enum DemoScenario { normal, loading, empty, offline }

/// Sample data held in memory until there is a backend.
class FakeDealerRepository implements DealerRepository {
  DemoScenario _scenario = DemoScenario.normal;
  DashboardData _data = _sampleData();
  int _nextOrder = 1043;

  set scenario(DemoScenario value) {
    _scenario = value;
    if (value == DemoScenario.normal) _data = _sampleData();
    if (value == DemoScenario.empty) _data = _newDealer;
  }

  static const _products = <Product>[
    (id: 'p1', name: 'Sample product A', unit: 'carton', price: 2400),
    (id: 'p2', name: 'Sample product B', unit: 'carton', price: 3150),
    (id: 'p3', name: 'Sample product C', unit: 'bag', price: 1800),
    (id: 'p4', name: 'Sample product D', unit: 'box', price: 950),
  ];

  static const _newDealer = DashboardData(
    creditLimit: 500000,
    outstanding: 0,
    overdue: 0,
    overdueInvoices: 0,
    recentOrders: [],
  );

  static DashboardData _sampleData() {
    final now = DateTime.now();
    Order order(int id, int daysAgo, int items, int total, OrderStatus s) => (
      id: 'ORD-$id',
      date: now.subtract(Duration(days: daysAgo)),
      itemCount: items,
      total: total,
      status: s,
    );
    return DashboardData(
      creditLimit: 500000,
      outstanding: 157500,
      overdue: 42000,
      overdueInvoices: 2,
      recentOrders: [
        order(1042, 0, 12, 28800, OrderStatus.pending),
        order(1041, 1, 8, 25200, OrderStatus.confirmed),
        order(1039, 3, 20, 36000, OrderStatus.shipped),
        order(1036, 6, 15, 47250, OrderStatus.delivered),
        order(1031, 9, 4, 3800, OrderStatus.cancelled),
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
  Future<Order> placeOrder(Map<String, int> quantities) async {
    await _request();
    var items = 0;
    var total = 0;
    for (final product in _products) {
      final quantity = quantities[product.id] ?? 0;
      items += quantity;
      total += quantity * product.price;
    }
    if (total > _data.availableCredit) {
      throw const OrderException('This order is over your available credit.');
    }
    final order = (
      id: 'ORD-${_nextOrder++}',
      date: DateTime.now(),
      itemCount: items,
      total: total,
      status: OrderStatus.pending,
    );
    _data = DashboardData(
      creditLimit: _data.creditLimit,
      outstanding: _data.outstanding + total,
      overdue: _data.overdue,
      overdueInvoices: _data.overdueInvoices,
      recentOrders: [order, ..._data.recentOrders.take(4)],
    );
    return order;
  }
}
