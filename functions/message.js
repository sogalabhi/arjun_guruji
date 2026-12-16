"use strict";

// Pure helpers, kept apart from firebase-admin so they can be tested alone.

/** FCM topic every installed app subscribes to (see Settings in the app). */
const TOPIC = "all";

/** Android channel the app creates at start-up. Must match the app. */
const CHANNEL_ID = "announcements";

function clean(value) {
  return typeof value === "string" ? value.trim() : "";
}

/**
 * Whether a newly created Notifications document should be pushed:
 * it is visible, has not opted out with sendPush: false, and was not sent yet.
 */
function shouldSend(doc) {
  if (!doc) return false;
  if (doc.isVisible !== true) return false;
  if (doc.sendPush === false) return false;
  if (doc.pushSentAt) return false;
  return true;
}

/**
 * The FCM message for one announcement.
 * @param {string} id the document id
 * @param {object} doc the document data
 */
function buildMessage(id, doc) {
  const title = clean(doc.title);
  const body = clean(doc.description);
  const image = clean(doc.image);
  const link = clean(doc.onTapLink);

  const notification = { title, body };
  if (image) notification.imageUrl = image;

  const message = {
    topic: TOPIC,
    notification,
    android: {
      priority: "high",
      notification: { channelId: CHANNEL_ID, tag: id },
    },
    apns: {
      headers: { "apns-priority": "10" },
      payload: { aps: { sound: "default" } },
    },
    data: { notificationId: id, link },
  };
  if (image) message.apns.fcm_options = { image };
  return message;
}

module.exports = { TOPIC, CHANNEL_ID, shouldSend, buildMessage };
