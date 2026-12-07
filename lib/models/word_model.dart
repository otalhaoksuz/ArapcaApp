/// Data model representing a vocabulary word in the Arabic learning app.
class Word {
  final int id;
  final String arabic;
  final String turkish;
  final String? root;
  final String? type;
  final String? exampleAr;
  final String? exampleTr;

  const Word({
    required this.id,
    required this.arabic,
    required this.turkish,
    this.root,
    this.type,
    this.exampleAr,
    this.exampleTr,
  });

  /// Factory constructor to create a [Word] instance from a JSON map (e.g., assets/words.json).
  factory Word.fromJson(Map<String, dynamic> json) {
    return Word(
      id: json['id'] as int,
      arabic: json['arabic'] as String,
      turkish: json['turkish'] as String,
      root: json['root'] as String?,
      type: json['type'] as String?,
      exampleAr: json['example_ar'] as String?,
      exampleTr: json['example_tr'] as String?,
    );
  }

  /// Converts the [Word] instance into a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'arabic': arabic,
      'turkish': turkish,
      'root': root,
      'type': type,
      'example_ar': exampleAr,
      'example_tr': exampleTr,
    };
  }

  /// Factory constructor to create a [Word] instance from an SQLite row map.
  factory Word.fromMap(Map<String, dynamic> map) {
    return Word(
      id: map['id'] as int,
      arabic: map['arabic'] as String,
      turkish: map['turkish'] as String,
      root: map['root'] as String?,
      type: map['type'] as String?,
      exampleAr: map['example_ar'] as String?,
      exampleTr: map['example_tr'] as String?,
    );
  }

  /// Converts the [Word] instance into an SQLite map representation.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'arabic': arabic,
      'turkish': turkish,
      'root': root,
      'type': type,
      'example_ar': exampleAr,
      'example_tr': exampleTr,
    };
  }

  /// Returns a copy of this [Word] with updated fields.
  Word copyWith({
    int? id,
    String? arabic,
    String? turkish,
    String? root,
    String? type,
    String? exampleAr,
    String? exampleTr,
  }) {
    return Word(
      id: id ?? this.id,
      arabic: arabic ?? this.arabic,
      turkish: turkish ?? this.turkish,
      root: root ?? this.root,
      type: type ?? this.type,
      exampleAr: exampleAr ?? this.exampleAr,
      exampleTr: exampleTr ?? this.exampleTr,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Word &&
        other.id == id &&
        other.arabic == arabic &&
        other.turkish == turkish &&
        other.root == root &&
        other.type == type &&
        other.exampleAr == exampleAr &&
        other.exampleTr == exampleTr;
  }

  @override
  int get hashCode {
    return Object.hash(id, arabic, turkish, root, type, exampleAr, exampleTr);
  }

  @override
  String toString() {
    return 'Word(id: $id, arabic: $arabic, turkish: $turkish, root: $root, type: $type)';
  }
}
