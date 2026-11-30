import 'package:flutter/material.dart';

enum PlaybackRepeatMode { off, all, one }

enum LibrarySortOrder { recentlyAdded, titleAsc, artistAsc, durationDesc }

enum MediaPermissionState { granted, denied, notRequested }

enum LibraryLoadState { idle, ready, loading, empty, error }

enum PremiumPurchaseState {
  notPurchased,
  pending,
  purchased,
  error,
  unavailable,
}

@immutable
class LyricLine {
  const LyricLine({required this.timestamp, required this.text});

  final Duration timestamp;
  final String text;
}

@immutable
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.folder,
    required this.genre,
    required this.duration,
    required this.artworkSeed,
    this.contentUri,
    this.hasEmbeddedArt = true,
    this.isInstrumental = false,
    this.lyrics,
  });

  final String id;
  final String? contentUri;
  final String title;
  final String artist;
  final String album;
  final String folder;
  final String genre;
  final Duration duration;
  final String artworkSeed;
  final bool hasEmbeddedArt;
  final bool isInstrumental;
  final List<LyricLine>? lyrics;

  String get durationFormatted {
    final m = duration.inMinutes;
    final s = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

@immutable
class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.description,
    required this.trackIds,
    required this.artworkSeed,
    this.isSmart = false,
  });

  final String id;
  final String name;
  final String description;
  final List<String> trackIds;
  final String artworkSeed;
  final bool isSmart;

  Playlist copyWith({
    String? name,
    String? description,
    List<String>? trackIds,
  }) {
    return Playlist(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      trackIds: trackIds ?? this.trackIds,
      artworkSeed: artworkSeed,
      isSmart: isSmart,
    );
  }
}

@immutable
class DiscoverArtist {
  const DiscoverArtist({
    required this.id,
    required this.name,
    required this.genre,
    required this.bio,
    required this.licenseNote,
    required this.artworkSeed,
  });

  final String id;
  final String name;
  final String genre;
  final String bio;
  final String licenseNote;
  final String artworkSeed;
}

@immutable
class EqPreset {
  const EqPreset({
    required this.id,
    required this.name,
    required this.bandsDb,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final List<double> bandsDb;
  final bool isCustom;
}
