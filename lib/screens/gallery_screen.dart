import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/media_item.dart';
import '../widgets/video_player_widget.dart';
import '../widgets/image_viewer.dart';
import 'add_media_screen.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<MediaItem> _mediaItems = [];
  final DatabaseHelper _db = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    _loadMedia();
  }

  Future<void> _loadMedia() async {
    final items = await _db.getAllMediaItems();
    setState(() {
      _mediaItems = List.from(items);
    });
  }

  Future<void> _deleteMedia(MediaItem item) async {
    try {
      final file = File(item.path);
      if (await file.exists()) {
        await file.delete();
      }
      
      await _db.deleteMediaItem(item.id!);
      
      _loadMedia();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Медиа удалено')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка при удалении: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Галерея'),
        backgroundColor: Theme.of(context).primaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMedia,
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: _mediaItems.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.photo_library, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Нет медиафайлов'),
                  SizedBox(height: 8),
                  Text(
                    'Нажмите + для добавления',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _mediaItems.length,
              itemBuilder: (context, index) {
                final item = _mediaItems[index];
                return Card(
                  margin: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (item.type == 'image') {
                            if (File(item.path).existsSync()) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ImageViewer(imagePath: item.path),
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Файл не найден')),
                              );
                            }
                          }
                        },
                        child: item.type == 'image'
                            ? FutureBuilder<bool>(
                                future: File(item.path).exists(),
                                builder: (context, snapshot) {
                                  if (snapshot.hasData && snapshot.data == true) {
                                    return Image.file(
                                      File(item.path),
                                      height: 300,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Container(
                                          height: 300,
                                          color: Colors.grey[300],
                                          child: const Center(
                                            child: Icon(Icons.broken_image, size: 50),
                                          ),
                                        );
                                      },
                                    );
                                  }
                                  return Container(
                                    height: 300,
                                    color: Colors.grey[300],
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                },
                              )
                            : VideoPlayerWidget(
                                videoPath: item.path,
                                autoPlay: false,
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on, size: 16),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${item.latitude.toStringAsFixed(6)}, ${item.longitude.toStringAsFixed(6)}',
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () => _deleteMedia(item),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4),
                        child: Text(
                          'Добавлено: ${DateFormat('dd.MM.yyyy HH:mm:ss').format(item.createdAt)}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddMediaScreen()),
          );
          if (result == true) {
            _loadMedia();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}