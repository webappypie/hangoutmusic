import '../models/music_models.dart';

/// Development fixtures for Phase 1 UI/state verification.
/// Marked explicitly as local fixtures; never presented as a live commercial catalogue.
abstract final class DevFixtures {
  static const List<Track> tracks = [
    Track(
      id: 'trk_1',
      title: 'Midnight Drive',
      artist: 'Nova Lane',
      album: 'Neon Horizons',
      folder: '/Music/Synthwave',
      genre: 'Electronic',
      duration: Duration(minutes: 4, seconds: 18),
      artworkSeed: 'midnight_drive_nova',
      lyrics: [
        LyricLine(timestamp: Duration(seconds: 0), text: 'Streetlights blur past the passenger glass'),
        LyricLine(timestamp: Duration(seconds: 18), text: 'Static hums low on the dashboard dial'),
        LyricLine(timestamp: Duration(seconds: 38), text: 'Every mile feels lighter after midnight'),
        LyricLine(timestamp: Duration(seconds: 62), text: 'Hold the frequency till the morning comes'),
        LyricLine(timestamp: Duration(seconds: 90), text: 'Violet sky over empty coastal roads'),
      ],
    ),
    Track(
      id: 'trk_2',
      title: 'Blossom Days',
      artist: 'Ira Sky',
      album: 'Spring Sketches',
      folder: '/Music/Acoustic',
      genre: 'Indie Pop',
      duration: Duration(minutes: 3, seconds: 42),
      artworkSeed: 'blossom_days_ira',
      lyrics: [
        LyricLine(timestamp: Duration(seconds: 0), text: 'Warm wind through the open window'),
        LyricLine(timestamp: Duration(seconds: 24), text: 'Petals drift across the courtyard stone'),
        LyricLine(timestamp: Duration(seconds: 50), text: 'Nothing hurried, nothing overdue'),
      ],
    ),
    Track(
      id: 'trk_3',
      title: 'City Lights',
      artist: 'Harbor Echo',
      album: 'After Hours',
      folder: '/Music/Electronic',
      genre: 'Electronic',
      duration: Duration(minutes: 3, seconds: 56),
      artworkSeed: 'city_lights_harbor',
      isInstrumental: true,
    ),
    Track(
      id: 'trk_4',
      title: 'Tidal Hearts',
      artist: 'Wave & Wind',
      album: 'Saltwater',
      folder: '/Music/Indie',
      genre: 'Acoustic',
      duration: Duration(minutes: 4, seconds: 05),
      artworkSeed: 'tidal_hearts_wave',
    ),
    Track(
      id: 'trk_5',
      title: 'Silent Fields',
      artist: 'Evan Rowe',
      album: 'Northern Quiet',
      folder: '/Music/Ambient',
      genre: 'Ambient',
      duration: Duration(minutes: 5, seconds: 12),
      artworkSeed: 'silent_fields_evan',
      isInstrumental: true,
    ),
    Track(
      id: 'trk_6',
      title: 'Paper Planes',
      artist: 'Kite Route',
      album: 'Rooftop Tapes',
      folder: '/Music/Indie',
      genre: 'Indie Pop',
      duration: Duration(minutes: 3, seconds: 29),
      artworkSeed: 'paper_planes_kite',
      hasEmbeddedArt: false,
    ),
    Track(
      id: 'trk_7',
      title: 'Golden Hour',
      artist: 'Maple Coast',
      album: 'Late Summer',
      folder: '/Music/Acoustic',
      genre: 'Acoustic',
      duration: Duration(minutes: 3, seconds: 48),
      artworkSeed: 'golden_hour_maple',
    ),
    Track(
      id: 'trk_8',
      title: 'Velvet Skies',
      artist: 'Aria North',
      album: 'Open Air',
      folder: '/Music/Discover',
      genre: 'Indie Pop',
      duration: Duration(minutes: 3, seconds: 52),
      artworkSeed: 'velvet_skies_aria',
    ),
  ];

  static const List<Playlist> playlists = [
    Playlist(
      id: 'pl_fav',
      name: 'Favorites',
      description: 'Tracks you hearted across your library',
      trackIds: ['trk_1', 'trk_2', 'trk_7'],
      artworkSeed: 'pl_favorites_heart',
      isSmart: true,
    ),
    Playlist(
      id: 'pl_focus',
      name: 'Late Night Focus',
      description: 'Calm, distraction-free instrumentals and ambient cuts',
      trackIds: ['trk_3', 'trk_5', 'trk_1'],
      artworkSeed: 'pl_late_night_focus',
    ),
    Playlist(
      id: 'pl_road',
      name: 'Road Trip',
      description: 'Upbeat indie and coastal acoustic tracks',
      trackIds: ['trk_2', 'trk_4', 'trk_6', 'trk_7'],
      artworkSeed: 'pl_road_trip',
    ),
  ];

  static const List<DiscoverArtist> discoverArtists = [
    DiscoverArtist(
      id: 'art_aria',
      name: 'Aria North',
      genre: 'Indie Pop • Acoustic',
      bio: 'Independent songwriter sharing CC-BY-4.0 studio sessions.',
      licenseNote: 'CC-BY-4.0 • Artist-authorized pilot fixture',
      artworkSeed: 'velvet_skies_aria',
    ),
    DiscoverArtist(
      id: 'art_harbor',
      name: 'Harbor Echo',
      genre: 'Electronic • Ambient',
      bio: 'Hardware synth duo releasing royalty-cleared instrumentals.',
      licenseNote: 'Direct Artist License • Pilot fixture',
      artworkSeed: 'city_lights_harbor',
    ),
  ];

  static const List<String> eqBandLabels = [
    '31',
    '62',
    '125',
    '250',
    '500',
    '1K',
    '2K',
    '4K',
    '8K',
    '16K',
  ];

  static const List<EqPreset> eqPresets = [
    EqPreset(
      id: 'flat',
      name: 'Flat',
      bandsDb: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    ),
    EqPreset(
      id: 'bass',
      name: 'Bass',
      bandsDb: [6, 5, 4, 2, 0, -1, 0, 1, 2, 2],
    ),
    EqPreset(
      id: 'vocal',
      name: 'Vocal',
      bandsDb: [-2, -1, 0, 2, 4, 4, 3, 1, 0, -1],
    ),
    EqPreset(
      id: 'rock',
      name: 'Rock',
      bandsDb: [4, 3, 1, -1, -2, 0, 2, 4, 5, 4],
    ),
  ];
}
