class Movie {
  final int? id;
  final String title;
  final String? imagePath;

  const Movie({
    this.id,
    required this.title,
    this.imagePath,
  });

  Movie copyWith({
    int? id,
    String? title,
    String? imagePath,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'image_path': imagePath,
    };
  }

  static Movie fromMap(Map<String, Object?> map) {
    return Movie(
      id: map['id'] as int?,
      title: map['title'] as String,
      imagePath: map['image_path'] as String?,
    );
  }
}
