/// Address of a pile on a Variant table. Area names belong to the Variant.
library;

class PileRef {
  const PileRef(this.area, [this.index = 0]);
  const PileRef.stock() : this('stock');
  const PileRef.waste() : this('waste');
  const PileRef.foundation(int index) : this('foundation', index);
  const PileRef.tableau(int index) : this('tableau', index);

  final String area;
  final int index;

  bool sameAs(PileRef other) => area == other.area && index == other.index;

  @override
  bool operator ==(Object other) => other is PileRef && sameAs(other);

  @override
  int get hashCode => Object.hash(area, index);
}
