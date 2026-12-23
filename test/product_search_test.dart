import 'package:flutter_test/flutter_test.dart';

import 'package:dealer/features/dashboard/dealer_repository.dart';
import 'package:dealer/features/products/product_search.dart';

Product paint(String name) =>
    (id: name, name: name, pack: '1 L can', price: 100, shade: 0xFF000000);

final catalogue = [
  paint('Exterior Emulsion Sky Blue'),
  paint('Gloss Enamel Signal Red'),
  paint('Anti-Rust Primer Red Oxide'),
  paint('Wall Primer White'),
];

List<String> search(String query) => [
  for (final p in searchProducts(catalogue, query).products) p.name,
];

void main() {
  test('hammingDistance counts differing positions', () {
    expect(hammingDistance('primer', 'primer'), 0);
    expect(hammingDistance('primar', 'primer'), 1);
    expect(hammingDistance('karolin', 'kathrin'), 3);
    expect(() => hammingDistance('red', 'reds'), throwsArgumentError);
  });

  test('exact matches ignore case, word order and partial words', () {
    expect(search('PRIMER'), hasLength(2));
    expect(search('white wall'), ['Wall Primer White']);
    expect(search('ena'), ['Gloss Enamel Signal Red']);
    expect(search('antirust'), ['Anti-Rust Primer Red Oxide']);
  });

  test('wrong letters fall back to the closest names', () {
    expect(searchProducts(catalogue, 'enemel').isExact, isFalse);
    expect(search('enemel'), ['Gloss Enamel Signal Red']);
    expect(search('sky blve'), ['Exterior Emulsion Sky Blue']);
    expect(search('wall primar'), ['Wall Primer White']);
  });

  test('unrelated or blank queries find nothing', () {
    expect(search('zzzzzz'), isEmpty);
    expect(search('xq'), isEmpty);
    expect(search('  - '), isEmpty);
  });
}
