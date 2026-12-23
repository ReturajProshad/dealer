import '../dashboard/dealer_repository.dart';

/// Number of positions at which two strings of equal length differ.
int hammingDistance(String a, String b) {
  if (a.length != b.length) {
    throw ArgumentError('Hamming distance needs strings of equal length');
  }
  var distance = 0;
  for (var i = 0; i < a.length; i++) {
    if (a.codeUnitAt(i) != b.codeUnitAt(i)) distance++;
  }
  return distance;
}

typedef SearchResult = ({List<Product> products, bool isExact});

/// Finds products whose name contains every word of [query].
///
/// If nothing matches exactly, returns the names closest by Hamming distance,
/// so a few wrong letters ("primar", "enemel") still find the product. Hamming
/// distance compares letters position by position, so a missing or extra letter
/// shifts the rest of the word and usually won't match.
SearchResult searchProducts(List<Product> products, String query) {
  final queryWords = _words(query);
  if (queryWords.isEmpty) return (products: const [], isExact: true);

  final matches = <({Product product, int distance})>[];
  for (final product in products) {
    final nameWords = _words(product.name);
    var total = 0;
    for (final word in queryWords) {
      final distance = _distanceToName(word, nameWords);
      if (distance == null) {
        total = -1;
        break;
      }
      total += distance;
    }
    if (total >= 0) matches.add((product: product, distance: total));
  }

  final exact = [
    for (final m in matches)
      if (m.distance == 0) m.product,
  ];
  if (exact.isNotEmpty) return (products: exact, isExact: true);
  matches.sort((a, b) => a.distance.compareTo(b.distance));
  return (products: [for (final m in matches) m.product], isExact: false);
}

List<String> _words(String text) => text
    .toLowerCase()
    .split(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true))
    .where((word) => word.isNotEmpty)
    .toList();

/// Wrong letters allowed in a word of [length] letters.
int _allowedMistakes(int length) => switch (length) {
  < 3 => 0,
  < 6 => 1,
  _ => 2,
};

/// The smallest distance between [word] and equally long text starting at any
/// word of the name, or null when nothing is close enough. Comparing with the
/// start of words makes results appear while the user is still typing.
int? _distanceToName(String word, List<String> nameWords) {
  final name = nameWords.join();
  if (name.contains(word)) return 0;
  int? best;
  var start = 0;
  for (final nameWord in nameWords) {
    final end = start + word.length;
    if (end > name.length) break;
    final distance = hammingDistance(word, name.substring(start, end));
    if (distance <= _allowedMistakes(word.length) &&
        (best == null || distance < best)) {
      best = distance;
    }
    start += nameWord.length;
  }
  return best;
}


//01700000001 dealer and other are not registered user .. so use this number for dealer and if the user is not registered goto registration screen