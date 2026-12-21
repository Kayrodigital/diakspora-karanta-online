import assert from "node:assert/strict";
import { meetingLink, meetingProvider } from "../src/features/v3/platform/meetingLink.ts";

const zoom = "https://us02web.zoom.us/j/987654321?pwd=code";
const meet = "https://meet.google.com/abc-defg-hij";
assert.equal(meetingLink("Rejoindre la réunion Zoom : " + zoom + "\nCode : 123"), zoom);
assert.equal(meetingLink("Voici la salle (" + meet + ")."), meet);
assert.equal(meetingProvider(zoom), "zoom");
assert.equal(meetingProvider(meet), "meet");
assert.equal(meetingLink("https://zoom.us.example.test/j/987"), undefined);
assert.equal(meetingLink("https://zoom.us@exemple.test/j/987"), undefined);
assert.equal(meetingLink("http://meet.google.com/abc-defg-hij"), undefined);
assert.equal(meetingLink("https://meet.google.com:8443/abc-defg-hij"), undefined);
assert.equal(meetingLink("https://meet.google.com"), undefined);
console.log("PASS import des liens Zoom/Meet et refus des destinations inattendues");
