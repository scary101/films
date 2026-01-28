import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'models.dart';
import 'crud.dart';
import 'theme.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final MovieRepository _repo = MovieRepository();
  late Future<List<Movie>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = _repo.getAllMovies();
    setState(() {});
  }

  Future<String> _saveImageToAppDir(XFile picked) async {
    final dir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(dir.path, 'movie_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final ext = p.extension(picked.path).isNotEmpty ? p.extension(picked.path) : '.jpg';
    final fileName = 'movie_${DateTime.now().millisecondsSinceEpoch}$ext';
    final newPath = p.join(imagesDir.path, fileName);

    final savedFile = await File(picked.path).copy(newPath);
    return savedFile.path;
  }

  Future<void> _deleteImageFileIfExists(String? path) async {
    if (path == null || path.trim().isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {
    }
  }
  Future<void> _addMovieDialog() async {
    final titleController = TextEditingController();
    String? pickedImagePath;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            Future<void> pickImage() async {
              final picker = ImagePicker();
              final XFile? file = await picker.pickImage(
                source: ImageSource.gallery,
                imageQuality: 85,
              );
              if (file != null) {
                final savedPath = await _saveImageToAppDir(file);
                setLocalState(() {
                  pickedImagePath = savedPath;
                });
              }
            }

            return AlertDialog(
              title: const Text('Добавить фильм'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Название',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 56,
                          height: 56,
                          color: Colors.black12,
                          child: pickedImagePath == null
                              ? const Icon(Icons.image_outlined)
                              : Image.file(
                            File(pickedImagePath!),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: pickImage,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Выбрать картинку'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    await _deleteImageFileIfExists(pickedImagePath);
                    if (ctx.mounted) Navigator.of(ctx).pop(false);
                  },
                  child: const Text('Отмена'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text('Добавить'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      final title = titleController.text.trim();
      await _repo.addMovie(title: title, imagePath: pickedImagePath);
      _reload();
    }
  }
  Future<void> _editMovieDialog(Movie movie) async {
    final titleController = TextEditingController(text: movie.title);

    String? currentImagePath = movie.imagePath;
    String? newPickedImagePath;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            Future<void> pickImage() async {
              final picker = ImagePicker();
              final XFile? file = await picker.pickImage(
                source: ImageSource.gallery,
                imageQuality: 85,
              );
              if (file != null) {
                final savedPath = await _saveImageToAppDir(file);
                setLocalState(() {
                  newPickedImagePath = savedPath;
                });
              }
            }

            void removeImage() {
              setLocalState(() {
                newPickedImagePath = '';
              });
            }

            String? previewPath;
            if (newPickedImagePath != null) {
              previewPath = newPickedImagePath!.isEmpty ? null : newPickedImagePath;
            } else {
              previewPath = currentImagePath;
            }

            return AlertDialog(
              title: const Text('Редактировать фильм'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Название',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 56,
                          height: 56,
                          color: Colors.black12,
                          child: previewPath == null
                              ? const Icon(Icons.image_outlined)
                              : Image.file(
                            File(previewPath),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OutlinedButton.icon(
                              onPressed: pickImage,
                              icon: const Icon(Icons.photo_library_outlined),
                              label: const Text('Заменить'),
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: removeImage,
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Убрать фото'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    if (newPickedImagePath != null && newPickedImagePath!.isNotEmpty) {
                      await _deleteImageFileIfExists(newPickedImagePath);
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop(false);
                  },
                  child: const Text('Отмена'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text('Сохранить'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != true) return;
    if (movie.id == null) return;

    final newTitle = titleController.text.trim();
    String? finalImagePath;
    if (newPickedImagePath == null) {
      finalImagePath = currentImagePath;
    } else if (newPickedImagePath!.isEmpty) {
      finalImagePath = null;
    } else {
      finalImagePath = newPickedImagePath;
    }

    final oldPath = movie.imagePath;
    final oldAndDifferent = oldPath != null &&
        oldPath.isNotEmpty &&
        (finalImagePath == null || finalImagePath != oldPath);
    if (oldAndDifferent) {
      await _deleteImageFileIfExists(oldPath);
    }

    final updated = movie.copyWith(
      title: newTitle,
      imagePath: finalImagePath,
    );

    await _repo.updateMovie(updated);
    _reload();
  }
  Future<void> _deleteMovie(Movie movie) async {
    final id = movie.id;
    if (id == null) return;

    await _repo.deleteMovie(id);
    await _deleteImageFileIfExists(movie.imagePath);

    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.themeController.mode;
    final isDark = mode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Любимые фильмы'),
        actions: [
          IconButton(
            tooltip: 'Сменить тему',
            onPressed: () => widget.themeController.toggleLightDark(),
            icon: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
          ),
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addMovieDialog,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Movie>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Ошибка: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final movies = snapshot.data ?? [];
          if (movies.isEmpty) {
            return const Center(
              child: Text('Список пуст. Нажми + чтобы добавить фильм.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: movies.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final movie = movies[index];

              return Dismissible(
                key: ValueKey(movie.id ?? '${movie.title}-$index'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  color: Colors.red,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (_) async {
                  return await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Удалить фильм?'),
                      content: Text('Удалить "${movie.title}"?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Отмена'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Удалить'),
                        ),
                      ],
                    ),
                  ) ??
                      false;
                },
                onDismissed: (_) => _deleteMovie(movie),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Colors.black12),
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 56,
                      height: 56,
                      color: Colors.black12,
                      child: (movie.imagePath == null || movie.imagePath!.isEmpty)
                          ? const Icon(Icons.movie_outlined)
                          : Image.file(
                        File(movie.imagePath!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                  title: Text(movie.title),
                  subtitle: const Text('Нажми чтобы редактировать'),
                  onTap: () => _editMovieDialog(movie),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Удалить фильм?'),
                          content: Text('Удалить "${movie.title}"?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Отмена'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text('Удалить'),
                            ),
                          ],
                        ),
                      ) ??
                          false;
                      if (ok) _deleteMovie(movie);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
