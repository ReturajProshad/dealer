import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/dealer_repository.dart';

/// Delivery details typed in the cart. The dashboard keeps them alive, so they
/// survive going back to add more products.
final orderDetailsProvider =
    NotifierProvider.autoDispose<OrderDetailsController, OrderDetails>(
      OrderDetailsController.new,
    );

class OrderDetailsController extends Notifier<OrderDetails> {
  static const OrderDetails _empty = (
    deliveryDate: null,
    reference: '',
    note: '',
  );

  @override
  OrderDetails build() => _empty;

  void setDeliveryDate(DateTime? value) => state = (
    deliveryDate: value,
    reference: state.reference,
    note: state.note,
  );

  void setReference(String value) => state = (
    deliveryDate: state.deliveryDate,
    reference: value,
    note: state.note,
  );

  void setNote(String value) => state = (
    deliveryDate: state.deliveryDate,
    reference: state.reference,
    note: value,
  );

  void clear() => state = _empty;
}
