import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/music_models.dart';

class HangoutDatabase {
  HangoutDatabase._(this._db);

  final Database _db;

  static Future<HangoutDatabase> open() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'hangout_music.db');
    final db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tracks (
            id TEXT PRIMARY KEY,
            content_uri TEXT,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album TEXT NOT NULL,
            folder TEXT NOT NULL,
            genre TEXT NOT NULL,
            duration_ms INTEGER NOT NULL,
            artwork_seed TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_tracks_artist ON tracks(artist)');
        await db.execute('CREATE INDEX idx_tracks_album ON tracks(album)');

        await db.execute('''
          CREATE TABLE favorites (
            track_id TEXT PRIMARY KEY,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE playlists (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            description TEXT NOT NULL,
            artwork_seed TEXT NOT NULL,
            is_smart INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE playlist_tracks (
            playlist_id TEXT NOT NULL,
            track_id TEXT NOT NULL,
            position INTEGER NOT NULL,
            PRIMARY KEY (playlist_id, track_id)
          )
        ''');

        await db.execute('''
          CREATE TABLE play_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            track_id TEXT NOT NULL,
            played_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_history_track ON play_history(track_id)');

        await db.execute('''
          CREATE TABLE excluded_folders (
            folder TEXT PRIMARY KEY
          )
        ''');
      },
    );
    return HangoutDatabase._(db);
  }

  Future<void> upsertTracks(List<Track> tracks) async {
    final batch = _db.batch();
    for (final t in tracks) {
      batch.insert(
        'tracks',
        {
          'id': t.id,
          'content_uri': t.contentUri,
          'title': t.title,
          'artist': t.artist,
          'album': t.album,
          'folder': t.folder,
          'genre': t.genre,
          'duration_ms': t.duration.inMilliseconds,
          'artwork_seed': t.artworkSeed,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Track>> loadTracks() async {
    final rows = await _db.query('tracks');
    return rows
        .map((r) => Track(
              id: r['id'] as String,
              contentUri: r['content_uri'] as String?,
              title: r['title'] as String,
              artist: r['artist'] as String,
              album: r['album'] as String,
              folder: r['folder'] as String,
              genre: r['genre'] as String,
              duration: Duration(milliseconds: r['duration_ms'] as int),
              artworkSeed: r['artwork_seed'] as String,
            ))
        .toList();
  }

  Future<void> recordPlay(String trackId) async {
    await _db.insert('play_history', {
      'track_id': trackId,
      'played_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<Map<String, int>> getPlayCounts() async {
    final rows = await _db.rawQuery(
      'SELECT track_id, COUNT(*) as cnt FROM play_history GROUP BY track_id',
    );
    return {
      for (final r in rows) r['track_id'] as String: (r['cnt'] as num).toInt(),
    };
  }

  Future<void> setFavorite(String trackId, bool isFavorite) async {
    if (isFavorite) {
      await _db.insert(
        'favorites',
        {
          'track_id': trackId,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } else {
      await _db.delete(
        'favorites',
        where: 'track_id = ?',
        whereArgs: [trackId],
      );
    }
  }

  Future<void> close() => _db.close();
}
