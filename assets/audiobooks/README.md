# Audiobook timing data

`gurudaari/index.json` and `gurudaari/chapN.json` are copies of the website's
`src/features/audiobook/gurudaari/` files (repo `arjun-guruji-web`). Update them
by copying the whole folder again when the website's files change; the two must stay identical.

* `index.json`: the 38 chapters (0 = ಪೀಠಿಕೆ ... `chaplast`) with title, duration in seconds, mp3 and timing file names.
* `chapN.json`: sentence timings `{start, end, role, text, spoken?}`. Roles: H heading, N narrator, V verse, G gurus, M Arjuna/men, F women.

The MP3s are not bundled. They are in Firebase Storage (bucket `arjun-guruji-app.appspot.com`) under
`Audiobooks/gurudaari/chapN.mp3`. Audio chapter n is book chapter n + 1.
