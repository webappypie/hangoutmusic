# Hangout — QA, Testing and Release Gates

## 1. Test pyramid

- Unit tests: domain rules, playlists, sorting, filtering, metadata mapping, purchase state.
- Widget tests: key screens, empty/loading/error states, themes and accessibility semantics.
- Integration tests: permissions, MediaStore, player controls, queue, background service, purchases.
- Device tests: real Android devices across OEMs and Android versions.
- Performance tests: large libraries, artwork memory, scan speed, battery and startup.
- Policy checks: permissions, ads, privacy disclosures, copyrighted content, billing.

## 2. Mandatory playback matrix

Test:
- app foreground/background;
- screen locked;
- notification controls;
- Bluetooth connect/disconnect;
- wired headset unplug;
- incoming call/audio focus loss;
- navigation between apps;
- process death and app restart;
- queue restoration;
- missing/deleted source file;
- revoked media permission;
- corrupt/unsupported file;
- audio route changes;
- low-memory conditions;
- battery saver and OEM background restrictions.

## 3. Library matrix

- empty device;
- one song;
- thousands of tracks;
- duplicate metadata;
- missing tags;
- unicode and non-Latin filenames;
- long artist/album names;
- multiple artists;
- compilation albums;
- hidden/excluded folders;
- media added/removed while app runs;
- permission denial and revocation;
- unsupported formats.

## 4. UI checks

- small, medium and large screens;
- dark and light themes;
- large font and display scaling;
- screen readers;
- touch target sizes;
- landscape where supported;
- low-end device performance;
- no overflow, clipped text or broken artwork.

## 5. Release gates

A release candidate is blocked unless:
- all P0 acceptance criteria pass;
- no known crash or data-loss defect;
- no critical playback defect;
- static analysis is clean;
- test suite passes;
- release signing is verified and not debug;
- purchase and restore flows tested;
- ad configuration tested and remotely disableable;
- privacy policy and Data safety are accurate;
- rights for all bundled/discovered content are documented;
- WAPCentral outage does not break local playback;
- APK/AAB installed and smoke-tested on physical device(s);
- release notes and rollback plan exist.

## 6. Evidence

Store:
- test report;
- device/OS matrix;
- screenshots/video for key flows;
- build artifact checksum;
- signing verification output (never signing secret);
- dependency/license report;
- known limitations;
- final release checklist.

## 7. Truthful status

Use:
- DONE_VERIFIED
- DONE_AUTOMATED
- IMPLEMENTED_UNVERIFIED
- BLOCKED
- NOT_STARTED

Do not say "all tests passed" without listing the actual commands and results. Do not say device-tested if only emulator or static tests were used.
