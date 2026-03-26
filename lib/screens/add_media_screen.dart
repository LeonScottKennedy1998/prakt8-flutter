import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../database/database_helper.dart';
import '../models/media_item.dart';
import '../services/location_service.dart';

class AddMediaScreen extends StatefulWidget {
  const AddMediaScreen({super.key});

  @override
  State<AddMediaScreen> createState() => _AddMediaScreenState();
}

class _AddMediaScreenState extends State<AddMediaScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  bool _isLoading = false;

  Future<void> _addMedia(ImageSource source, bool isVideo) async {
    setState(() => _isLoading = true);

    try {
      bool hasLocation = await LocationService.checkAndRequestPermission();
      double lat = 0.0, lng = 0.0;
      if (hasLocation) {
        (lat, lng) = await LocationService.getCurrentLocation();
      }

      File? sourceFile;
      
      if (isVideo) {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.video,
          allowMultiple: false,
        );
        if (result != null && result.files.single.path != null) {
          sourceFile = File(result.files.single.path!);
        }
      } else {
        final pickedFile = await ImagePicker().pickImage(source: source);
        if (pickedFile != null) {
          sourceFile = File(pickedFile.path);
        }
      }

      if (sourceFile != null) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final random = DateTime.now().microsecondsSinceEpoch;
        final fileName = '${timestamp}_$random';
        final extension = isVideo ? '.mp4' : '.jpg';
        
        final appDir = await getApplicationDocumentsDirectory();
        final mediaDir = Directory('${appDir.path}/media');
        
        if (!await mediaDir.exists()) {
          await mediaDir.create(recursive: true);
        }
        
        final newPath = '${mediaDir.path}/$fileName$extension';
        
        await sourceFile.copy(newPath);
        
        final existingItems = await _db.getAllMediaItems();
        final exists = existingItems.any((item) => item.path == newPath);
        
        if (!exists) {
          final mediaItem = MediaItem(
            path: newPath,
            type: isVideo ? 'video' : 'image',
            latitude: lat,
            longitude: lng,
            createdAt: DateTime.now(),
          );

          await _db.insertMediaItem(mediaItem);
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Медиа добавлено')),
            );
            Navigator.pop(context, true);
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Файл уже существует')),
            );
          }
        }
      }
    } catch (e) {
      print('Ошибка при добавлении медиа: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить медиа'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _addMedia(ImageSource.camera, false),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Сделать фото'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => _addMedia(ImageSource.gallery, false),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Выбрать фото'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => _addMedia(ImageSource.gallery, true),
                    icon: const Icon(Icons.videocam),
                    label: const Text('Выбрать видео'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Геопозиция будет добавлена автоматически',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}