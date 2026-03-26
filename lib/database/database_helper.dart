import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/media_item.dart';
import '../models/audio_item.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'gallery_music.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE media_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        path TEXT NOT NULL,
        type TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE audio_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertMediaItem(MediaItem item) async {
    Database db = await database;
    return await db.insert('media_items', item.toMap());
  }

  Future<List<MediaItem>> getAllMediaItems() async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'media_items',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => MediaItem.fromMap(maps[i]));
  }

  Future<void> deleteMediaItem(int id) async {
    Database db = await database;
    await db.delete('media_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> insertAudioItem(AudioItem item) async {
    Database db = await database;
    return await db.insert('audio_items', item.toMap());
  }

  Future<List<AudioItem>> getAllAudioItems() async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'audio_items',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => AudioItem.fromMap(maps[i]));
  }

  Future<void> deleteAudioItem(int id) async {
    Database db = await database;
    await db.delete('audio_items', where: 'id = ?', whereArgs: [id]);
  }
}