import 'package:flutter_test/flutter_test.dart';
import 'package:splyzo_supplier/app_state.dart';

void main() {
  test('dashboard stats demo data se bante hain', () {
    final SupplierState state = SupplierState();
    expect(state.newOrdersCount, 1);
    expect(state.pendingQuotesCount, 2);
    expect(state.deliveredEarnings, 9600);
  });
}
