# App ↔ website parity plan

Compared 16 Dec 2026: Flutter app `arjun_guruji` (v2.2.4+21) against the website `arjun-guruji-web`.
The website is the reference. Each item says what the site does, what the app does today, and what to build.
Size: **S** under a day, **M** 1–3 days, **L** a week or more.

Web paths are relative to `arjun-guruji-web/src/`; app paths to `arjun_guruji/lib/`.

---

## 0. Security and content (do first)

| # | Item | Status |
|---|---|---|
| 0.1 | `service-account.json` (Play upload account `automated-deployment-service`), `keystore.txt`, `key.jks` and `upload_certificate.pem` were in the public GitHub history | **Done 16 Dec 2026:** removed from all history, force-pushed, `.gitignore` updated |
| 0.2 | Revoke key `769c64ce…` in Google Cloud → IAM → Service accounts → `automated-deployment-service` → Keys; create a new key; replace GitHub secret `SERVICE_ACCOUNT_JSON` | **Owner, today** |
| 0.3 | Admin screen has no password: `_login()` skips the check (`features/Admin/presentation/pages/admin_login_page.dart`), and it opens on a double-tap of Guruji's image | S |
| 0.4 | Check Firestore and Storage security rules. Neither repo has them; the app's admin pages write to Firestore without signing in, so the rules may allow anyone to write. Storage is still on rules_version 1 | S |
| 0.5 | Events: extend "Arati at Santa Nivasa" (`recurringEvent2`, every Monday) past 31 Dec 2025 | Data |
| 0.6 | Events: add Datta Jayanti and Sri Sridhara Swamigala Jayanti on 23 Dec 2026 | Data |
| 0.7 | Event `4K9TzN0hmNPOJB2WGrK4` is Matrushri Rangalakshmi Ammanavara Janmadinotsava (15 Dec 2025) with its ID as its title: fix the title or delete | Data |
| 0.8 | `Gallery` Firestore doc points to `Gallery/1.jpg`…`25.jpg`, which are gone. The 12 photos that exist are `Gallery/img1`…`img12` (`img1,4–9` .jpeg, `img2,3,11,12` .jpg, `img10` .png) | See §13 |

---

## 1. Home

| Web | App today | Build | Size |
|---|---|---|---|
| **Today card** (`features/home/TodayCard.jsx`). Date line "Wednesday, 16 December · IST". Left column: city, then the Panchanga in Kannada in sankalpa order: Samvatsara, Ayana, Ritu, (Adhika) Masa, Paksha, **Tithi with end time** ("… ವರೆಗೆ", "ನಾಳೆ … ವರೆಗೆ" when it ends tomorrow), Vaara. Link "Panchang →". Right column: "Happening now" (pulsing dot, "Until 6:00 pm" / "All day today" / "Until Sat 17 Oct"), else "Today's programme", else "Next programme", with title and when ("Today · 6:00 pm", "Thu 15 Oct · Weekly", "Sat 17 – Sun 18 Oct"); "Details →"; "+N more happening now". Each column has its own loading skeleton and Try again | Nothing | New `TodayCard` widget. Needs §4 (Samvatsara, Ayana, Ritu, tithi end) and §5 (event grouping) | M |
| Small round Guruji photo, "Sri Arjuna Avadhoota Guruji", "SNSDS Trust · Mysuru" | Large image, about a third of the screen | Shrink to a header row like the site | S |
| Search bar "Search books, audio, lyrics…" opens global search | None | §2 | — |
| 7 tiles, icon + label: Books, **Audiobooks**, Astottara, Audio, Lyrics, Events, **Contact** | 6 image tiles; "Connect"; no Audiobooks | Add Audiobooks (and Gallery, §13); rename Connect → Contact | S |
| Tile shows an equaliser and "Now playing" while its audio plays | No | Add | S |
| Settings is a labelled button | Icon only; bell always shows a red dot | Label it; red dot only for unread notifications | S |

---

## 2. Global search (`/search`, `data/search.js`, `features/search/SearchPage.jsx`)

The site searches the titles of every book, astottara, audio track and lyric from one box. Matching works in Kannada script **or Kannada typed in English letters**: "sreedhara", "shridhar" and "ಶ್ರೀಧರ" all find ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ.

- `toLatin()`: Kannada → English letters (anusvara rules such as ಮಂಗಳ "mangala" but ಅರ್ಜುನಂ "arjunam").
- Sound-alike spellings reduced to one form (ordered regex rules, one word at a time): ee/i, oo/u, sh/s, v/w, th/t, doubled letters and so on.
- ಋ expanded both ways ("ru" and "ri").
- Score per query word: 3 for a whole word, 2 for the start of a word, 1 for inside a word (so "guru charitre" finds ಗುರುಚರಿತ್ರೆ). Best matches first.
- Results show image, title and section (Book / Astottara / Audio · category / Lyrics · category) and open the item.
- Empty state: "Nothing found. Try a different word or spelling."
- The same matcher drives the search boxes on the Books, Astottara and Lyrics lists. **Lyrics has "Search all lyrics" across every category** on the categories page.

App today: plain `contains()` on each list; no global search; no lyrics search across categories.
Build: port `search.js` to Dart. It was written as plain tables and ordered regexes so it ports line by line, together with `test/search.test.js`. Then add a Search screen and use the matcher on every list. **M**

---

## 3. Audiobooks (Gurudaari): entirely missing in the app

Data: `features/audiobook/gurudaari/index.json` (38 chapters, 0 = ಪೀಠಿಕೆ … `chaplast`) plus one `chapN.json` per chapter of timed sentences `{start, end, role, text, spoken?}`. Roles: H heading, N narrator, V verse, G gurus, M Arjuna/men, F women. MP3s are in Storage under `Audiobooks/gurudaari/chapN.mp3`. Audio chapter n = book chapter n+1.

| Screen / behaviour | Details | Size |
|---|---|---|
| Shelf (`/audiobooks`) | Cover, title, subtitle, total length ("4 h 22 min"), progress ring of the whole book, "Continue: chapter N at m:ss" | S |
| Book page | Chapter list with number, title, length, ring per chapter (heard at ≥97%), "Continue" card | S |
| Read-along screen | Chapter text; the **sentence being spoken is lit up**; verses set as verse lines; **tap any sentence to play from there**; the page **follows the voice** with a smooth spring scroll, keeping the sentence about a third of the way down; scrolling by hand stops following and shows a **"Back to now"** pill; progress bar; time | L |
| Controls | Previous chapter, −10 s, Play/Pause (loading ring), +10 s, Next chapter; **speed 0.75 / 1 / 1.25 / 1.5 / 2×** (remembered, audiobooks only); **sleep timer 5/10/15/30/45/60 min or "end of chapter"**, with a volume fade at the end and a live countdown; chapter list sheet; light/sepia/dark switch; "Read this chapter without audio" link to the book | M |
| Playback | Uses the global player: mini player, lock-screen controls, background play, plays straight on through chapters; never shuffles or repeats | M |
| Progress | Saved per chapter wherever it plays (screen, mini player, lock screen, leaving the app); a finished chapter hands over to the next; `?t=` link opens at a time | S |
| Links from Books | Gurudaari book page shows an "Audiobook · length · text follows the voice" card; every chapter of the book has a "Listen to this chapter" footer | S |

App build: add an audiobook kind to `GlobalAudioPlayerBloc` (just_audio `setSpeed`, no shuffle/repeat, sleep timer); bundle the timing JSON files as assets, or put them in Storage and cache them; read-along screen with `scrollable_positioned_list` (already a dependency). **L overall**

---

## 4. Panchang

### 4a. Engine (blocker)
The app uses `tithi_engine` (`features/EventManagement/domain/services/panchang_service.dart`). It gives tithi, paksha, lunar month, sunrise/sunset and tithi segments; **Samvatsara and Ritu are set to empty strings**. It has no Nakshatra, Yoga, Karana, Rashi, moonrise/moonset or Muhurtas.

The site uses `@ishubhamx/panchangam-js` 3.0.0 + `astronomy-engine`, with its own fixes in `data/panchangDetails.js` and `data/panchangConventions.js`: the Naga Karana transition at 360→0°, traditional Dur Muhurta weekday table, weekday colours, elapsed Shaka/Kali years.

**Times differ today:** the app's Yamaganda/Gulika weekday table differs from the site's (the site's is the accepted one, per `docs/web_rebuild_plan.md`). The same day shows different Yamaganda and Gulika on the site and in the app.

Options (decision needed):
1. Port the needed calculations to Dart: Sun/Moon apparent longitude, Lahiri ayanamsa, rise/set, transition search. Largest job, fully offline.
2. Find a Dart astronomy library with apparent Sun/Moon longitudes and rise/set, then port only `panchangDetails.js`.
3. Run the site's JS engine in the app (`flutter_js`).

Whichever is chosen, verify against the site's `test/panchangDetails.test.js` (ten published Mysuru dates, 30 s tolerance) and `test/fixtures/panchang.json`. **L**

### 4b. Full Panchang page (`/panchang`, `features/panchang/PanchangDetails.jsx`)

| Section | Fields |
|---|---|
| Controls | Date picker + "Today"; searchable city list (saved); **Language ಕನ್ನಡ / English**; **Time format: Panchanga (24+, e.g. 30:29:03 = 6:29:03 next morning) / Clock** |
| Header | Paksha + Tithi, city, "Amanta Panchanga · all times in IST" |
| Date and calendar | Date, Gregorian month, weekday, **weekday colour**, **elapsed Shalivahana Shaka year**, **elapsed Kali year**, Samvatsara, **Ayana (Vedic/sidereal)**, **Ayana (Drik/tropical)**, **Ritu (lunar)**, **Ritu (solar/Drik)** |
| Panchanga at sunrise | Paksha, lunar month (Amanta, with Adhika), **Tithi + end time**, **Nakshatra + end**, **Yoga + end**, **Karana + end**, **Moon Rashi**, **Sun Rashi** |
| Sun and Moon | Sunrise, sunset, **day length**, **night length**, **next sunrise**, **moonrise**, **moonset** (with "no event on this civil day" note) |
| Kaala and Muhurta | Rahu Kaala, Yamaganda, Gulika, **Abhijit Muhurta** ("not observed on Wednesdays"), **Dur Muhurta** (one or two windows) |
| From sunrise to next sunrise | Lists of every **Tithi**, **Nakshatra**, **Yoga** and **Karana** change, each with start–end and "continues through next sunrise" |
| About these timings | Expandable notes: IST, 24+ notation, moonrise convention, Amanta, coordinates and elevation |

App today: Panchang card under the calendar with Tithi, month, sunrise/sunset, Rahu/Yamaganda/Gulika, tithi segments and a city picker. No separate page, no Kannada names.
Also port the Kannada vocabulary (`data/panchangKannada.js`) and time formatting (`data/panchangFormatting.js`). **M once 4a is done**

---

## 5. Events (redesigned on the site, 16 Dec 2026; the app should copy this)

The old design (both platforms) was built around the stored data: tool buttons and empty sections first, weekly programmes shown as dated one-off cards, festivals as dozens of identical cards (Past opened to ~13,500 px), full postal addresses on every card. The site now uses one screen:

- **List | Calendar** switch at the top (`/events`, `/events?view=calendar&date=`; old `/events/calendar` links redirect). No search, Refresh or Panchang buttons.
- **Today · Thu, 17 Dec**: today's programmes with the time (or "All day" / "Weekly") in the left block; running ones say "Happening now". Hidden when empty.
- **Coming up**: date block (weekday, day, month), title, time and venue *name* (text before the first comma; "TBD" hidden). Empty: "No special programmes announced yet. Weekly programmes continue as usual."
- **Every week**: one row per weekly programme, weekday block, "Today / Tomorrow / Next: 21 Dec · venue". No fake dates.
- **Past programmes**: by year, newest first, 5 shown, then "Show older programmes (N)". Photo counts on rows.
- **Series**: events with the same optional `series` field (e.g. "ನವರಾತ್ರಿ 2026") are one row ("11–20 Oct · 21 programmes · 15 photos") that opens `/events/series/:slug`: day-by-day schedule plus all photos.
- **Calendar view**: month grid with a dot on days that have programmes, selected day's rows underneath, "Back to today", "Next programme: …" when the day is empty, "Panchang for this day".
- **Details**: large photo, series link, date and time in large text, venue without repeats or placeholders, **Directions** and **Share** buttons, About, Schedule (time column), Photos, Videos. The internal "Schedule: 13 Apr 2025 – 31 Dec 2030" line and the Interested count are gone.

Logic: `agenda()`, `seriesList()`, `findSeries()`, `venueName()` in the site's `data/eventSchedule.js`, tested in `test/eventAgenda.test.js`. Port both to Dart. **M**

App today additionally has the grouping bugs (running multi-day events vanish; recently finished ones hidden for 7 days) and an auto-scrolling carousel; the redesign replaces all of it.

Data: set `series` on the Navaratri 2025 (`nv_day*`) and Navaratri 2026 documents so they group.

## 6. Audio (music)

| Web | App today | Size |
|---|---|---|
| Category tiles show **track count** | No count | S |
| Category page: artwork, **Play all** and **Shuffle** buttons, numbered tracks, **"Lyrics" tag**, the current row shows equaliser + "Now playing" / "Paused"; "Untitled track" for an empty title | Plain list | S |
| Player tabs **Image / Lyrics / Up next** with a sliding pill; lyrics use the reader text size | Two toggle icons | S |
| **Back 10 s / Forward 10 s** (also on the lock screen) | None | S |
| Previous restarts the track after 3 s, otherwise goes back (wraps; random with Shuffle) | Different | S |
| Repeat **Off plays through the list** and stops at the end, staying on the last track paused at 0:00 with the mini player still shown | Repeat Off stops after every track; the player is hidden at the end | S |
| No dialog on leaving the player | "Keep playing / Stop & leave" dialog | S |
| Error: "Couldn't play this track. Check your internet and try again." + Try again; resumes at the same position when the connection returns | Generic | S |
| Every control has a text label; Shuffle/Repeat state in words | Icons only | S |
| Mini player: artwork, title, category, Play/Pause, Close, **thin progress line** | Present; no progress line | S |

---

## 7. Books

| Web | App today | Size |
|---|---|---|
| Chapter book: **"Continue reading: chapter N"** card at the top, then a chapter list | Opens the reader with chapters | S |
| Gurudaari: audiobook card on the book page; "Listen to this chapter" at the end of each chapter | — | with §3 |
| PDF: one slim row with page x of y, ‹ ›, zoom − +; reopens at the saved page | Downloads, then `flutter_pdfview` with a page slider and jump | S (save/restore the page) |
| Phonetic search | `contains()` | with §2 |

## 8. Astottara and Lyrics
- Phonetic search on both lists (§2).
- Lyrics: **search all lyrics across every category** on the categories page; search within a category.
- The reader is at parity (sections, contents, in-text search, saved position, themes). Nothing to do.

---

## 9. Contact

| Web | App today | Size |
|---|---|---|
| One page: **"Tap to contact"** row (Call, WhatsApp channel, Directions to Gurunivasa); **"Visit us"**: Gurunivasa and the Ashrama with addresses, Kannada directions and map links; **"Online"**: Website, YouTube, Facebook, Instagram, Threads | Three pages: Connect (fixed 150×100 tiles), Contact Us, Donate | S |

Donate stays app-only; `plan.md` moves it to Home.

## 10. Settings
App is ahead (push notifications, Panchang city, Share app, version, Reset). Add a **Privacy policy** link (`PRIVACY_POLICY.md`; the site has `/privacy`). **S**

---

## 11. Cross-cutting

- **Open site links in the app** (Android App Links for `/events/…`, `/audio/…`, `/audiobooks/…`, `/books/…`) so shared links open the app. **M**
- Text at least 16 for body / 14 secondary (16 places use 10–13), 48 dp tap targets, labels on icons, test at the largest system font size. **M**
- Motion: shared player artwork transition, tile press scale, stagger fixes (see `plan.md` §3). **M**

## 12. App-only (website deferred these on purpose)
Push notifications and the popup, Donate/UPI, admin, offline cache (Hive) for books/astottara/lyrics, PDF download, update prompt.

---

## 13. Gallery (new on both)

Photos: the 12 general photos in Storage `Gallery/img1`…`img12`, the same images the app bundles as `assets/img1…img12`. No albums.

- **Data:** new `gallery` Firestore collection, one document per photo: `imageUrl`, `order`, optional `caption`. That makes adding photos later a one-document change, instead of the old `count` + `baseUrl` scheme that needs sequential file names.
- **Web:** `/gallery` (today it redirects to `/events`): photo grid → full-screen viewer (reuse `features/events/PhotoViewer.jsx`), home tile "Gallery", lazy images.
- **App:** replace the dead `features/Gallery/presentation/pages/gallery_page.dart` + `gallery_remote_ds.dart` with the same design, reusing `FullScreenImageViewer`; home tile.
- Size: **S** each.

---

## Suggested order

1. §0 security and event data.
2. §5 event grouping bug + §6 audio fixes (all small, users notice them).
3. §13 Gallery (web + app).
4. §2 global search.
5. §4a Panchang engine decision → §4b page → §1 Today card.
6. §3 Audiobooks.
7. §7–§11.
