"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const { shouldSend, buildMessage } = require("./message");

test("visible, not yet sent: send", () => {
  assert.equal(shouldSend({ isVisible: true }), true);
  assert.equal(shouldSend({ isVisible: true, sendPush: true }), true);
});

test("hidden, opted out, or already sent: do not send", () => {
  assert.equal(shouldSend({ isVisible: false }), false);
  assert.equal(shouldSend({}), false);
  assert.equal(shouldSend({ isVisible: true, sendPush: false }), false);
  assert.equal(shouldSend({ isVisible: true, pushSentAt: new Date() }), false);
  assert.equal(shouldSend(undefined), false);
});

test("message goes to topic all with the announcement channel and data", () => {
  const m = buildMessage("abc", {
    title: " Homa ",
    description: "Tomorrow at 9",
    image: "https://x.org/a.jpg",
    onTapLink: "https://arjunguruji.vercel.app/events/e1",
  });
  assert.equal(m.topic, "all");
  assert.deepEqual(m.notification, {
    title: "Homa",
    body: "Tomorrow at 9",
    imageUrl: "https://x.org/a.jpg",
  });
  assert.equal(m.android.notification.channelId, "announcements");
  assert.equal(m.android.notification.tag, "abc");
  assert.ok(m.apns.payload.aps);
  assert.deepEqual(m.data, {
    notificationId: "abc",
    link: "https://arjunguruji.vercel.app/events/e1",
  });
});

test("no image and no link: no imageUrl, empty link string", () => {
  const m = buildMessage("abc", { title: "T", description: "D" });
  assert.equal("imageUrl" in m.notification, false);
  assert.equal(m.apns.fcm_options, undefined);
  assert.equal(m.data.link, "");
  // FCM data values must all be strings.
  for (const v of Object.values(m.data)) assert.equal(typeof v, "string");
});
