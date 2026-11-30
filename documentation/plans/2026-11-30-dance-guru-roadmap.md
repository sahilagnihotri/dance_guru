# Dance Guru: product roadmap

> **Status:** agreed in conversation on 2026-11-30. Each project gets its own design doc before it is built.

## What it is

Dance Guru is a native iPhone app that teaches partner dancing the way a good instructor does. It helps you hear the music (beat, phrase, strong and weak counts), shows you the right steps as an animated couple, watches you practise through the camera and tells you what to fix, points you to social dances near you, and helps you find a partner.

Tango comes first, with Milonga and Vals as sub-styles inside Tango. Bachata and Salsa are later modes, and the data model must allow them from day one.

The first user is Sahil, a tango learner in Oslo. The app is built so it can later go to the App Store.

## The four projects, in build order

| # | Project | Core of it | Design doc |
|---|---------|-----------|------------|
| 1 | Tango basics | Step library, two-figure animation with extra views, mic beat detection, generated practice sequences, leader or follower mode, saving videos | `2026-11-30-tango-basics-design.md` |
| 2 | Camera instructor | Record yourself, on-device body tracking (Apple Vision), measured feedback (on the beat, collecting feet, axis), coaching text from Apple's on-device language model | to write |
| 3 | Event calendar | Milongas, prácticas and classes near you for the selected mode. Oslo first | to write |
| 4 | Partner finding and community | Nickname profiles, "want to dance?" requests, DMs only after acceptance, reporting, blocking, 18+ | to write |

## Decisions already made

- **Platform:** native SwiftUI iPhone app. Real-time audio, camera body tracking, 3D figures and the on-device model all work best natively.
- **Backend:** CloudKit (Sahil's choice, because it is free with the Apple Developer Program and needs no auth server; the iCloud account is the identity). Personal data uses the private database. Community features (project 4) will use the public database. The community code sits behind a small Swift protocol so it could move to a self-hosted Supabase on Sahil's servers later, if Android support or server-side moderation becomes necessary.
- **Community style:** nicknames, not full anonymity. Profile shows nickname, role, level, age band (never exact age), city, availability. Photos and real names optional. A DM thread opens only after the other person accepts a request. Report, block and an objectionable content filter are required by App Store guideline 1.2. The app is 18+.
- **Feedback engine (project 2):** Apple Vision body pose, then plain code measures the dancing, then the on-device Foundation Models framework turns the numbers into instructor-style text. A language model does not judge the video directly.
- **Music:** the app listens through the microphone. It never reads Apple Music or Spotify audio (DRM prevents it). The user picks the style (Tango, Milonga, Vals) and the app checks the tempo.
- **Saved videos:** kept in the app, with "Save to Photos". The app tells the user that sharing recordings containing commercial music publicly is their responsibility.

## Known facts that affect later projects

- `oslo.tango.no` returned HTTP 502 on 2026-11-30, and `tango.no` is a Shopify shop, not a calendar. Many tango events are only on Facebook, which has no public events API. Project 3 must find a reliable source (a curated feed plus scraping where a site allows it).
- How well Apple Vision tracks two people in a close embrace is unverified. Solo practice tracking comes first in project 2.
