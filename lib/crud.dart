import 'package:sqflite/sqflite.dart';

import 'db.dart';
import 'models.dart';

class MovieRepository {
  MovieRepository({AppDatabase? db})
      : _dbProvider = db ?? AppDatabase.instance;

  final AppDatabase _dbProvider;

  static const String table = 'movies';

  Future<Movie> addMovie({
    required String title,
    String? imagePath,
  }) async {
    final Database db = await _dbProvider.database;

    final id = await db.insert(
      table,
      {
        'title': title,
        'image_path': imagePath,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    return Movie(id: id, title: title, imagePath: imagePath);
  }
  Future<List<Movie>> getAllMovies() async {
    final Database db = await _dbProvider.database;

    final rows = await db.query(
      table,
      orderBy: 'id DESC',
    );

    return rows.map(Movie.fromMap).toList();
  }
  Future<Movie?> getMovieById(int id) async {
    final Database db = await _dbProvider.database;

    final rows = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return Movie.fromMap(rows.first);
  }

  Future<bool> updateMovie(Movie movie) async {
    if (movie.id == null) {
      throw ArgumentError('Movie.id is null. Cannot update without id.');
    }

    final Database db = await _dbProvider.database;

    final count = await db.update(
      table,
      movie.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [movie.id],
    );

    return count > 0;
  }

  Future<bool> deleteMovie(int id) async {
    final Database db = await _dbProvider.database;

    final count = await db.delete(
      table,
      where: 'id = ?',
      whereArgs: [id],
    );

    return count > 0;
  }

}
