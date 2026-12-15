/// Look of the Now Playing screen. Classic and CD are free; the rest are
/// Premium.
enum PlayerStyle {
  classic('Classic', 'Album art'),
  cd('CD', 'Your album art on a spinning disc'),
  turntable('Turntable', 'Spinning record and tonearm', premium: true),
  cassette('Cassette', 'Tape winds between the reels', premium: true),
  vintageRadio('Vintage radio', 'Wooden set with a tuning dial', premium: true),
  boombox('Boombox', 'Speakers pulse while it plays', premium: true);

  const PlayerStyle(this.label, this.description, {this.premium = false});
  final String label;
  final String description;
  final bool premium;
}
