"use strict";

const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const logger = require("firebase-functions/logger");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");
const { FieldValue } = require("firebase-admin/firestore");
const { shouldSend, buildMessage } = require("./message");

initializeApp();

/**
 * When an announcement is added to `Notifications`, send it to every phone
 * subscribed to the `all` topic, then stamp the document with `pushSentAt`
 * so it is never sent twice.
 *
 * Skipped when isVisible is not true, when sendPush is false, or when
 * pushSentAt is already set.
 *
 * `region` should be the region of the Firestore database (for the default
 * "nam5" multi-region this is us-central1).
 */
exports.sendAnnouncementPush = onDocumentCreated(
  { document: "Notifications/{id}", region: "us-central1" },
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const id = event.params.id;
    const doc = snapshot.data();
    if (!shouldSend(doc)) {
      logger.info("Not sending a push", { id });
      return;
    }

    const messageId = await getMessaging().send(buildMessage(id, doc));
    await snapshot.ref.update({ pushSentAt: FieldValue.serverTimestamp() });
    logger.info("Push sent", { id, messageId });
  },
);
