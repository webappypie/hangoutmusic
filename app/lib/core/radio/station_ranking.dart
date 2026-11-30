import 'dart:math';

import 'radio_models.dart';

/// User signals that influence ranking. All of them are local, visible and
/// editable by the user; nothing is inferred about the person.
class RankingSignals {
  const RankingSignals({
    this.region,
    this.preferredLanguages = const [],
    this.favoriteUuids = const {},
    this.hiddenUuids = const {},
    this.failedUuids = const {},
    this.dataSaver = false,
    this.modeTags = const [],
  });

  final String? region;
  final List<String> preferredLanguages;
  final Set<String> favoriteUuids;
  final Set<String> hiddenUuids;
  final Set<String> failedUuids;
  final bool dataSaver;
  final List<String> modeTags;
}

/// A station plus the human-readable reasons it ranked where it did.
class RankedStation {
  const RankedStation(this.station, this.score, this.reasons);
  final RadioStation station;
  final double score;
  final List<String> reasons;
}

/// Transparent ranking as described in the product research:
/// exact region / language match first, user favourites, stream health and
/// codec suitability, and popularity only as a weak tie-breaker.
List<RankedStation> rankStations(
  List<RadioStation> stations,
  RankingSignals signals,
) {
  final region = signals.region?.trim().toLowerCase();
  final langs = signals.preferredLanguages.map((l) => l.toLowerCase()).toSet();
  final modeTags = signals.modeTags.map((t) => t.toLowerCase()).toSet();

  final ranked = <RankedStation>[];
  for (final s in stations) {
    if (signals.hiddenUuids.contains(s.uuid) || !s.isUsable) continue;
    var score = 0.0;
    final reasons = <String>[];

    if (region != null &&
        region.isNotEmpty &&
        s.state.toLowerCase() == region) {
      score += 30;
      reasons.add('Broadcasts from ${s.state}');
    }
    final langMatch = s.languages.where(langs.contains).toList();
    if (langMatch.isNotEmpty) {
      score += 20;
      reasons.add('In ${_cap(langMatch.first)}');
    }
    final tagMatch = s.tags.where(modeTags.contains).toList();
    if (tagMatch.isNotEmpty) {
      score += 12 + min(tagMatch.length, 3) * 2;
      reasons.add('Tagged ${_cap(tagMatch.first)}');
    }
    if (signals.favoriteUuids.contains(s.uuid)) {
      score += 25;
      reasons.add('In your favourites');
    }
    if (signals.failedUuids.contains(s.uuid)) {
      score -= 40;
      reasons.add('Failed to play recently');
    }
    if (s.isSecureStream) score += 3;
    if (s.sslError) score -= 5;
    if (s.bitrateKbps > 0) {
      if (signals.dataSaver) {
        score += s.bitrateKbps <= 64 ? 8 : (s.bitrateKbps <= 96 ? 3 : -6);
      } else {
        score += s.bitrateKbps >= 96 ? 4 : 1;
      }
    }
    // Popularity: weak, logarithmic, capped.
    score += min(log(1 + max(0, s.votes)) / ln10 * 2.5, 10.0);
    score += min(max(0, s.clickTrend) / 10, 3.0);

    ranked.add(RankedStation(s, score, reasons));
  }
  ranked.sort((a, b) => b.score.compareTo(a.score));
  // The directory often lists the same station several times (one per stream
  // quality or mirror). Keep the best-ranked entry per normalized name.
  final seen = <String>{};
  return ranked
      .where((r) => seen.add(normalizeStationName(r.station.name)))
      .toList();
}

/// "SomaFM Groove Salad (128k MP3)" and "SomaFM Groove Salad" → "somafm groove salad".
String normalizeStationName(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), ' ')
    .replaceAll(
      RegExp(r'\b\d{2,3}\s?k(bps)?\b|\b(mp3|aac\+?|ogg|opus|flac|hls|hq|lq)\b'),
      ' ',
    )
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
