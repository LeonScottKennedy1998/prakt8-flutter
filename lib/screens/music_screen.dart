import 'dart:io';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../database/database_helper.dart';
import '../models/audio_item.dart';

class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  List<AudioItem> _audioItems = [];
  final DatabaseHelper _db = DatabaseHelper();
  AudioPlayer? _audioPlayer;
  int? _currentPlayingId;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAudio();
    _audioPlayer = AudioPlayer();
    _setupAudioListeners();
  }

  void _setupAudioListeners() {
    _audioPlayer?.positionStream.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }
    });

    _audioPlayer?.durationStream.listen((duration) {
      if (mounted && duration != null && duration.inSeconds > 0) {
        setState(() {
          _totalDuration = duration;
        });
      }
    });

    _audioPlayer?.playerStateStream.listen((state) {
      if (mounted) {
        if (state.processingState == ProcessingState.completed) {
          setState(() {
            _currentPlayingId = null;
            _currentPosition = Duration.zero;
            _totalDuration = Duration.zero;
          });
        }
        if (state.processingState == ProcessingState.loading) {
          setState(() {
            _isLoading = true;
          });
        }
        if (state.processingState == ProcessingState.ready) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    });
  }

  Future<void> _loadAudio() async {
    final items = await _db.getAllAudioItems();
    setState(() {
      _audioItems = List.from(items);
    });
  }

  Future<void> _addAudioByUrl() async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить аудио по URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Название',
                hintText: 'Введите название трека',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                labelText: 'URL',
                hintText: 'https://example.com/audio.mp3',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );

    if (result == true &&
        titleController.text.isNotEmpty &&
        urlController.text.isNotEmpty) {
      
      final audioItem = AudioItem(
        title: titleController.text,
        url: urlController.text,
        createdAt: DateTime.now(),
      );
      await _db.insertAudioItem(audioItem);
      await _loadAudio();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Аудио добавлено')),
        );
      }
    }
  }

  Future<void> _addAudioFromFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        String filePath = result.files.single.path!;
        String fileName = result.files.single.name;
        
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final appDir = await getApplicationDocumentsDirectory();
        final audioDir = Directory('${appDir.path}/audio');
        
        if (!await audioDir.exists()) {
          await audioDir.create(recursive: true);
        }
        
        final newPath = '${audioDir.path}/audio_$timestamp.mp3';
        await File(filePath).copy(newPath);
        
        final audioItem = AudioItem(
          title: fileName,
          url: newPath,
          createdAt: DateTime.now(),
        );
        await _db.insertAudioItem(audioItem);
        await _loadAudio();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Аудио добавлено из файла')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  Future<void> _deleteAudio(AudioItem item) async {
    try {
      if (item.url.startsWith('/') || item.url.contains('storage/emulated')) {
        final file = File(item.url);
        if (await file.exists()) {
          await file.delete();
        }
      }
      
      await _db.deleteAudioItem(item.id!);
      
      if (_currentPlayingId == item.id) {
        await _audioPlayer?.stop();
        setState(() {
          _currentPlayingId = null;
          _currentPosition = Duration.zero;
          _totalDuration = Duration.zero;
        });
      }
      
      await _loadAudio();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Аудио удалено')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  Future<void> _playAudio(AudioItem item) async {
    try {
      if (_currentPlayingId == item.id && _audioPlayer?.playing == true) {
        await _audioPlayer?.pause();
        return;
      }
      
      if (_currentPlayingId == item.id && _audioPlayer?.playing == false) {
        await _audioPlayer?.play();
        return;
      }
      
      setState(() {
        _isLoading = true;
        _currentPlayingId = item.id;
        _totalDuration = Duration.zero;
        _currentPosition = Duration.zero;
      });
      
      await _audioPlayer?.setUrl(item.url);
      await _audioPlayer?.play();
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Ошибка: $e');
      setState(() {
        _isLoading = false;
        _currentPlayingId = null;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Не удалось воспроизвести: ${item.title}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  String _formatDuration(Duration duration) {
    if (duration == Duration.zero) return "0:00";
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Музыка'),
        backgroundColor: Theme.of(context).primaryColor,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'url') {
                _addAudioByUrl();
              } else if (value == 'file') {
                _addAudioFromFile();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'url',
                child: Row(
                  children: [
                    Icon(Icons.link),
                    SizedBox(width: 8),
                    Text('Добавить по URL'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'file',
                child: Row(
                  children: [
                    Icon(Icons.audio_file),
                    SizedBox(width: 8),
                    Text('Выбрать из файлов'),
                  ],
                ),
              ),
            ],
            child: const Icon(Icons.add),
          ),
        ],
      ),
      body: _audioItems.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.music_note, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Нет аудиозаписей'),
                  SizedBox(height: 8),
                  Text(
                    'Нажмите + для добавления',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _audioItems.length,
              itemBuilder: (context, index) {
                final item = _audioItems[index];
                final isCurrentPlaying = _currentPlayingId == item.id;
                
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isCurrentPlaying && _audioPlayer?.playing == true
                              ? Colors.green
                              : (isCurrentPlaying ? Colors.orange : Colors.grey[300]),
                          child: isCurrentPlaying && _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  isCurrentPlaying && _audioPlayer?.playing == true
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                  color: isCurrentPlaying ? Colors.white : Colors.grey[700],
                                ),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: isCurrentPlaying ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          item.url.length > 50 
                              ? '${item.url.substring(0, 50)}...' 
                              : item.url,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteAudio(item),
                        ),
                        onTap: () => _playAudio(item),
                      ),
                      if (isCurrentPlaying && _totalDuration.inSeconds > 0)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            children: [
                              Slider(
                                value: _currentPosition.inSeconds.toDouble(),
                                max: _totalDuration.inSeconds.toDouble(),
                                onChanged: (value) {
                                  final newPosition = Duration(seconds: value.toInt());
                                  _audioPlayer?.seek(newPosition);
                                },
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(_formatDuration(_currentPosition)),
                                    Text(_formatDuration(_totalDuration)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}