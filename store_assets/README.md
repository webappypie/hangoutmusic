# Hangout — Google Play & promo assets

All app imagery here comes from the real app running on a physical Android phone (Xiaomi 2201116SI, Android 13, release build 1.2.0). Only the status bar is redrawn (a clean 9:41 bar with no personal notification icons). Demo audio ("Demo Sessions") is original music synthesized for this project. Every file can be regenerated from the scripts in `tools/branding/`.

| Asset | File | Spec | Play Console field |
|---|---|---|---|
| App icon | `play_icon_512.png` | 512×512 PNG, 32-bit, square (Play applies the mask) | App icon |
| Feature graphic | `feature_graphic.png` | 1024×500 PNG, 24-bit, no alpha | Feature graphic |
| Phone screenshots | `screenshots/01…08_*.png` | 8 × 1080×1920 PNG (9:16) | Phone screenshots (2–8) |
| Promo reel | `reels/hangout_reel_1080x1920.mp4` | 1080×1920, 30 fps, H.264 High + AAC 192 kbps, 26 s | Instagram Reels / YouTube Shorts / ads; for Play's "Video", upload to YouTube and paste the URL |
| Reel soundtrack | `reels/hangout_reel_music.wav` | 44.1 kHz stereo, original composition | — |
| Raw captures | `raw/*.png` | 1080×2400 device screenshots | source material |
| Icon preview | `icon_preview.png` | how the icon looks under square, squircle, circle and themed masks and at 48 px | review only |

Screenshot order and messages:
1. **Music that moves with you:** Home with live radio playing.
2. **Live radio from where you are:** local stations ranked for your area.
3. **Keeps playing in the background:** the radio player (live song info, sleep timer, data saver).
4. **A studio in your pocket:** the Studio hub.
5. **Edit with a live waveform:** Trim with selection, fades and the preview playhead.
6. **Merge & mix your tracks:** the Merge and Mix screens.
7. **Export your way:** the export result: Save to Music, Save as, Share. A footnote says WAV and 256 kbps need Premium.
8. **Make it yours:** the Aurora (dark), Ember (light) and Monsoon (light) palettes.

Reel storyboard (26 s, 104 BPM soundtrack):
- **0–2.6 s, brand intro:** the mark pops in with radio ripples, then the "Hangout" wordmark and tagline.
- **2.6–7.2 s, live radio:** recording of scrolling Home, then the Radio tab.
- **7.2–10.2 s, background play:** recording of the player.
- **10.2–14.4 s, Studio:** recording of the waveform loading, then selection and preview.
- **14.4–17.9 s, Merge · Mix · Export:** whip cuts timed to the beat.
- **17.9–21.4 s, palettes:** recording of switching palettes in Settings.
- **21.4–26 s, end card:** icon, wordmark, tagline, pillars and "Free on Android".

Regenerate:
```
python tools/branding/generate_icons.py
python tools/branding/store_screenshots.py
python tools/branding/feature_graphic.py
python tools/branding/reel_music.py
python tools/branding/reel_video.py <frames_dir>   # frames extracted from store_assets/reels/clips (git-ignored)
```

Content notes:
- Third-party station names and logos appear only as they do inside the app, from the radio-browser.info directory.
- No Google Play badge is used. The end card says "Free on Android", which is accurate: the app is free, with an optional one-time Premium purchase.
