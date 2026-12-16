# Announcements and push notifications

How an announcement reaches the app, and how to post one.

## What the app does

* **Notifications page** (bell on Home): lists the visible documents of the Firestore collection `Notifications`, grouped Today / This week / Earlier. The bell shows how many are new. The newest recent (7 days) new one also appears once as a bottom sheet when Home opens.
* **Push messages** go to the FCM topic `all`. Every install subscribes to it (unless the user turns notifications off in Settings).
* A tap on a push (or on the sheet, or the page's **Open** button) goes through one link resolver, see [Links](#links).

## Posting an announcement (Firebase console)

Firestore Database -> collection `Notifications` -> Add document (auto id).

| Field | Type | Notes |
| --- | --- | --- |
| `title` | string | Required. Short. |
| `description` | string | Required. Shown as the push text and on the page. |
| `dateTime` | timestamp | Required. When it was posted. Documents without it are skipped. Used for grouping and "2 hours ago". |
| `isVisible` | boolean | Required. `true` to show it. |
| `image` | string (URL) | Optional. Shown on the page, the sheet and in the push. |
| `onTapLink` | string (URL) | Optional. Where **Open** / **View** / a push tap goes. |
| `sendPush` | boolean | Optional. Set `false` to add an announcement to the page without sending a push. |
| `pushSentAt` | timestamp | Set by the function after it sends. Leave it empty; a document that already has it is never pushed. |

Add the document with `isVisible: true` and it is both listed in the app and, if the function is deployed, pushed. Hidden drafts (`isVisible: false`) are neither listed nor pushed.

The function runs when a document is **created**. Switching a draft to `isVisible: true` later does not send a push: create a new document instead, or send by hand (below).

## Links

`onTapLink` (and the `link` data value of a push) can be:

| Link | Opens |
| --- | --- |
| `https://arjunguruji.vercel.app/events/<firestore id>` | That programme in the app. The app has no slugs: if the id is not found, the Events screen opens. |
| `https://arjunguruji.vercel.app/events/series/<name>` | The series page, if the name matches. |
| `https://arjunguruji.vercel.app/events` | The Events screen. |
| `https://arjunguruji.vercel.app/audio`, `/audio/<categoryId>`, `/audio/<categoryId>/<trackId>` | The audio categories, a category, or a track. |
| Anything else (YouTube, Facebook, other sites) | The phone's browser or the matching app. |
| (empty) | A push tap opens the Notifications page; on the page there is no Open button. |

Any host works for `/events/...` and `/audio/...` paths, except well-known sites such as YouTube and Facebook. Bare paths like `/events/abc` work too.

## Automatic push (Cloud Function)

`functions/` holds one function, `sendAnnouncementPush`. On create of `Notifications/{id}` it sends, when `isVisible == true`, `sendPush != false` and there is no `pushSentAt`:

* an FCM message to topic `all` with `notification { title, body: description, imageUrl: image }`;
* Android channel `announcements`, `tag: <doc id>`;
* an `apns` payload for iPhones;
* `data { notificationId: <doc id>, link: <onTapLink or ""> }`;

then sets `pushSentAt` on the document.

### Deploying (not done by the app's build)

Cloud Functions need the **Blaze (pay as you go)** plan; the volume here is tiny, so the cost is normally zero.

```sh
cd functions && npm install && cd ..
firebase deploy --only functions
```

* Set `region` in `functions/index.js` to the region of the Firestore database if it is not US (the default `us-central1` fits `nam5`).
* `npm test` inside `functions/` runs the message-building tests (no Firebase needed).
* `functions/node_modules` is git-ignored.

The function runs only when a document is created, so editing a document (or clearing `pushSentAt`) never sends again. To send the same text again, create a new document or use the manual way below.

## Manual alternative (no function)

Firebase console -> Messaging -> New campaign -> Notification.

1. Enter the title, text and (optional) image.
2. Target: **Topic** `all`.
3. Additional options -> Custom data: key `link`, value the link (see table above). Optionally `notificationId` with the Firestore document id, so a tap marks that announcement read.
4. Android notification channel: `announcements` (so it uses the app's channel; the app also sets this as the default).

Also add the document in `Notifications` (with `sendPush: false` if the function is deployed) so it shows on the page.

## Phone behaviour

* **App open:** Android shows nothing for a push by itself; the app shows its own notification (same channel) and the bell badge refreshes.
* **App in background or closed:** Android shows the push. Tapping it opens the app and goes to the link (or the Notifications page).
* **Permission:** asked in the app after the user's first visit (second open, or ten seconds on Home on the first), with a short explanation first. "Not now" is respected for 30 days. Settings -> Push Notifications turns it on or off and shows when the phone has blocked notifications.
* The channel `announcements` is created when the app starts. A phone that has never started the new version shows pushes under the system default channel.
