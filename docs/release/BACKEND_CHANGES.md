# Backend, database and web changes for the Play Store launch

For the GemWorld backend (NestJS API at `api.gemworld.in/api/v1`), database, nginx and website teams.
Status re-checked against the live servers on 2026-12-02. The app side of every item is built and uses the live API (no 404 fallbacks left).

Priority:
- **P0**: Play review can reject the app or flag it without this.
- **P1**: needed for the policy features to really work (enforcement, moderation).
- **P2**: hardening and correctness.

| # | Item | Priority | Owner | Status 2026-12-02 |
|---|---|---|---|---|
| 1 | Reviewer demo accounts | P0 | Backend / ops | Open |
| 2 | Content reports API + moderation | P0 | Backend + admin panel | **Live** |
| 3 | User blocks API + enforcement | P0 / P1 | Backend | **Live** |
| 4 | `authorId` on live-show comments | P1 | Backend | **Live** |
| 5 | Account deletion: real purge + public web page | P0 | Backend + web | **Live** (`www.gemworld.in/delete-account`); recovery email link host not yet checked |
| 6 | WebSocket over TLS (nginx) | P0 for an honest Data safety answer | DevOps | **Live**; close port 3000 after release |
| 7 | `assetlinks.json` for app links | P1 | Web / DevOps | **Open**: 404 on www and jewelry |
| 8 | Firebase Android app `com.gemworld.app` | P0 (build blocker) | Firebase owner | **Done** |
| 9 | KYC data handling (PAN / Aadhaar) | P0 (legal + disclosure accuracy) | Backend + legal | Consent saved; encryption at rest, private PAN bucket and Aadhaar legal check **open** |
| 10 | Privacy policy updates | P0 | Legal / web | Live in English; Gujarati / Hindi open |
| 11 | Share links origin | P2 | Web | **Done** (`www.gemworld.in/share/<token>`) |
| 12 | Gem Agent key / proxy and moderation | P1 | Backend | **Live**; app uses the proxy, no key ships |
| 13 | Spotlight payments decision | Decision | Product | Open |
| 14 | Uptime and geo access during review | P0 | DevOps | Ongoing |
| 15 | Chat socket authentication | P0 (privacy) | Backend | **Live**, app sends the token from 1.0.0+2; switch on `SOCKET_REQUIRE_AUTH` later (section 15) |

---|---|---|---|
| 1 | Reviewer demo accounts | P0 | Backend / ops |
| 2 | Content reports API + moderation | P0 | Backend + admin panel |
| 3 | User blocks API + enforcement | P0 / P1 | Backend |
| 4 | `authorId` on live-show comments | P1 | Backend |
| 5 | Account deletion: real purge + public web page | P0 | Backend + web |
| 6 | WebSocket over TLS (nginx) | P0 for an honest Data safety answer | DevOps |
| 7 | `assetlinks.json` for app links | P1 | Web / DevOps |
| 8 | Firebase Android app `com.gemworld.app` | P0 (build blocker) | Firebase owner |
| 9 | KYC data handling (PAN / Aadhaar) | P0 (legal + disclosure accuracy) | Backend + legal |
| 10 | Privacy policy updates | P0 | Legal / web |
| 11 | Share links origin | P2 | Web |
| 12 | Gem Agent key / proxy and moderation | P1 | Backend |
| 13 | Spotlight payments decision | Decision | Product |
| 14 | Uptime and geo access during review | P0 | DevOps |

---

## 1. Reviewer demo accounts (P0)

Google reviewers must be able to sign in; this is the most common rejection reason. GemWorld login is username + password (`POST /auth/login`), so no OTP bypass is needed for login. Registration sends an email OTP, so reviewers must use existing accounts.

Create two accounts:

| Account | Requirements |
|---|---|
| `playreview.buyer` | Email verified, `isVerified=true`, at least one past order (any type), one chat thread with the demo seller, a wallet balance, an item in the cart. |
| `playreview.seller` | Seller role, admin-verified (KYC approved with dummy documents), 3–5 live listings, a received order, a chat with the buyer, a review on a jewellery listing. |

- Passwords never expire. No forced reset, no 2FA, no device binding.
- Exempt both accounts from login rate limits, the IP or country blocks in item 14, and "new device" emails.
- Use a sandbox or a ₹1 test product for any payment the reviewer might try. Do not let them buy real stock.
- Keep the accounts working permanently. Reviewers re-test on every update.

You enter the credentials and instructions in Play Console > App content > App access.

## 2. Content reports API (P0)

Required by Play's User Generated Content policy (chat, reviews, live comments) and AI-Generated Content policy (Gem Agent, Gem AI). **Live since 2 Dec 2026.** The app's help-center fallback is removed; older help-center questions starting `[Report]` came from earlier test builds.

### Table `content_reports`

| Column | Type | Notes |
|---|---|---|
| id | uuid PK | |
| reporter_id | uuid FK users | from the auth token |
| target_type | enum | `USER`, `CHAT_MESSAGE`, `REVIEW`, `LIVE_COMMENT`, `AI_RESPONSE` |
| target_id | varchar(191) | message / review / comment / AI message id, or user id |
| reported_user_id | uuid FK users, nullable | author of the content |
| reason | enum | `SPAM`, `HARASSMENT`, `SCAM`, `COUNTERFEIT`, `SEXUAL_OR_OFFENSIVE`, `AI_HARMFUL`, `AI_INACCURATE`, `OTHER` |
| details | text, nullable | at most 2000 characters |
| content_snapshot | text, nullable | at most 4000 characters (the content as the reporter saw it) |
| context | jsonb | for example `{chatThread, productId, productType, liveShow, prompt, assistant}` |
| platform | varchar(32) | `android-app` |
| status | enum, default `OPEN` | `OPEN`, `IN_REVIEW`, `ACTIONED`, `DISMISSED` |
| action_taken | text, nullable | |
| resolved_by | uuid, nullable | admin |
| resolved_at | timestamptz, nullable | |
| created_at | timestamptz | |

Indexes: `(status, created_at)`, `(target_type, target_id)`, `(reported_user_id)`. Unique `(reporter_id, target_type, target_id)`: a repeat report returns 200 and is not stored twice.

### `POST /reports` (auth required)

```json
{
  "targetType": "CHAT_MESSAGE",
  "targetId": "8c1e…",
  "reason": "SCAM",
  "details": "asked me to pay outside GemWorld",
  "reportedUserId": "u_123",
  "contentSnapshot": "send money to my UPI…",
  "context": { "chatThread": "DIAMOND~p1~u_123", "productId": "p1", "productType": "DIAMOND" },
  "platform": "android-app"
}
```

- Response `201 { "data": { "id": "...", "status": "OPEN" } }`.
- Validate the enums and lengths. Rate limit: 30 per user per hour (return 429).
- Self-reports and reports of your own content: 400.

### Moderation (admin panel)
- `GET /admin/reports?status=OPEN&targetType=` (paginated) and `PATCH /admin/reports/:id { status, actionTaken }`.
- Actions an admin needs:
  - hide a review (`hidden=true`, `hiddenReason`; these fields already exist on jewellery reviews)
  - delete a chat message
  - remove a live comment
  - suspend a user (`isBlocked`, already present on users; the app already signs blocked users out)
- Alert the moderators (email or Slack) on every new report. Aim to act within 24 hours; Google checks that reports lead to action.
- Optional auto-protection: hide a review after 3 distinct reports, pending admin review.

## 3. User blocks (P0 API, P1 enforcement)

The app already lets users block someone from the chat header menu, a live-comment long-press, and Settings > Blocked users. It keeps the list on the device (per account) and calls the API below as best effort (a 404 is ignored). Server enforcement is what makes blocking real for the other person.

### Table `user_blocks`
`id uuid PK, blocker_id uuid FK users, blocked_id uuid FK users, created_at timestamptz`, unique `(blocker_id, blocked_id)`, index `(blocked_id)`.

### Endpoints (auth required)
| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/blocks` | | `{ "data": [ { "userId": "u1", "name": "Asha M.", "createdAt": "…" } ] }` |
| POST | `/blocks` | `{ "userId": "u1" }` | 201, idempotent; blocking yourself returns 400 |
| DELETE | `/blocks/:userId` | | 200, idempotent |

### Enforcement
- **Chat socket send**: if either user has blocked the other, drop the message and emit the existing `CHAT_SEND_BLOCKED` event with `{ code: "USER_BLOCKED", message: "You can't message this person.", toId, productId }`. The app already shows that message above the composer.
- **`GET /chat` (threads)**: leave out threads with people the caller blocked.
- **Push (FCM)**: do not send `CHAT_MESSAGE` pushes to someone who blocked the sender. The app hides in-app banners itself but cannot stop a system notification.
- **Interested buyers / cart outreach**: leave blocked pairs out of seller outreach lists and private offers.
- **Live-show comments**: optional server-side filtering per viewer; the app already hides blocked authors locally.

## 4. `authorId` on live-show comments (P1)

Live chat payloads (REST history and the socket event) currently send `id`, `body`, `authorName`, `isSeller`, `createdAt`. Add **`authorId`**; the app reads `authorId`, `userId` or `author.id`. Without it, blocking a commenter falls back to hiding by display name, and reports carry no user id.

## 5. Account deletion (P0)

The app has the in-app flow: `POST /account-deletion/request`, a recovery window, and `POST /account-deletion/recover`. Play also requires the following.

**5a. Real deletion after the recovery window.** A daily job deletes or anonymises every account whose recovery date has passed. Freezing an account does not count as deletion.

| Data | Action |
|---|---|
| Profile: name, email, phones, username, photo, addresses | Delete, or replace with `deleted-<uuid>` |
| KYC: PAN number, PAN image (S3), Aadhaar, business documents, company logo | Delete the rows and the S3 objects |
| Bank account (`/user-bank-account`) | Delete |
| Chat messages sent by the user | Delete the content, or replace the sender name with "Deleted user" |
| Gem AI chat sessions, saved diamonds, wishlist, cart, recently viewed, inquiries | Delete |
| Reviews written | Delete, or anonymise the author as "Deleted user" |
| FCM device tokens, live-show join records, referral links | Delete |
| Orders, invoices, payments, refunds, wallet ledger | **Keep** only as tax law requires (GST: invoices for 72 months), detached from the deleted profile |

**5b. Public web page.** Play Console asks for a URL that works without the app, for example `https://gemworld.in/delete-account`. It must:
- name **GemWorld** (app and developer)
- list the in-app steps: Settings > Delete account
- offer a request form (email + password, or an email OTP) for people who no longer have the app. Backend: `POST /account-deletion/web-request { email }` sends a confirmation link, and confirming it runs the same deletion as the app.
- say which data is deleted, which is kept, and for how long (the table above)

**5c.** Add the same section to the privacy policy (item 10).

## 6. WebSocket over TLS (P0 for Data safety)

**Done 2 Dec 2026.** nginx now answers `101 Switching Protocols` on `wss://api.gemworld.in/socket.io/`. The app connects chat, live and auction sockets to `https://api.gemworld.in`; the cleartext `domain-config` and `ApiConfig._productionSocketOrigin` are removed, so the Data safety form can say data is encrypted in transit. Left: close public port 3000 once this build is the live one (older builds still use it).

nginx (inside the `api.gemworld.in` server block):

```nginx
location /socket.io/ {
    proxy_pass http://127.0.0.1:3000;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto https;
    proxy_read_timeout 3600s;
    proxy_send_timeout 3600s;
}
```

Check it with `curl -i -N -H "Connection: Upgrade" -H "Upgrade: websocket" -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: SGVsbG8sIHdvcmxkIQ==" "https://api.gemworld.in/socket.io/?EIO=4&transport=websocket"`. It must return `101 Switching Protocols`.

After this release is live, close public port 3000 in the security group.

## 7. `assetlinks.json` (P1)

`https://jewelry.gemworld.in/.well-known/assetlinks.json` currently returns 404, so WhatsApp order links open the browser instead of the app. Serve it with `Content-Type: application/json`, HTTP 200, no redirect:

```json
[{
  "relation": ["delegate_permission/common.handle_all_urls"],
  "target": {
    "namespace": "android_app",
    "package_name": "com.gemworld.app",
    "sha256_cert_fingerprints": [
      "<PLAY APP SIGNING SHA-256 from Play Console > App signing>",
      "51:D1:37:72:A4:7F:63:F2:07:58:58:92:F9:83:F4:7D:E1:55:5B:C8:90:47:F7:88:1A:CC:BD:E6:82:98:7C:F6"
    ]
  }
}]
```

The second fingerprint is the upload key; it lets sideloaded test builds verify too.

## 8. Firebase (P0, build blocker)

**Done 2 Dec 2026**: `google-services.json` has the `com.gemworld.app` client, and the app initialises Firebase with it. After the first Play upload, add the Play app-signing SHA-1 and SHA-256 to that Firebase app.

In Firebase console, project `gemworld-9c899`: Add app > Android > `com.gemworld.app`. Add the upload key SHA-1 `27:C2:1C:29:5D:6F:4E:85:99:47:B6:E0:43:40:B7:B4:38:A6:BF:0E` and, after the first Play upload, the Play app-signing SHA-1 and SHA-256. Send the new `google-services.json` to the app team.

Backend: if FCM sends use `restricted_package_name`, or tokens are filtered by package, accept `com.gemworld.app`. Keep `com.gemworld.notifications` for existing installs of the old test builds.

## 9. KYC data handling (P0)

The app now shows sellers this disclosure and requires a consent tick before PAN / Aadhaar: *"collected only to verify your business… sent securely… checked by our verification team, never shown to buyers or other sellers, and kept only as long as the law requires."* The backend must make that statement true:
- Encrypt PAN and Aadhaar numbers at the column level (or with KMS). Keep the PAN image in a **private** S3 bucket, reachable only through short-lived signed URLs.
- Never return these fields in any buyer-facing or public API. Restrict and log admin access.
- Store the consent: `kyc_consent_at` and `kyc_consent_version` on the seller profile. The app ticks consent before submit; the API can record it whenever a registration includes KYC fields.
- **Aadhaar (legal check)**: a private company generally may not collect or store full Aadhaar numbers unless it is authorised under the Aadhaar Act / UIDAI rules. Consider storing a masked Aadhaar (last 4 digits) or moving to DigiLocker / offline e-KYC. Take legal advice before launch.

## 10. Privacy policy (`https://gemworld.in/privacy`) (P0)

It must match the Data safety form and name:
- OpenAI: Gem Agent prompts and replies are sent to OpenAI.
- Razorpay (payments), Firebase Cloud Messaging (push token), LiveKit (live video).
- Live-show viewer analytics: an install id, device brand / model / OS, RAM, battery, carrier, network type, time zone and app version.
- KYC (PAN, Aadhaar, business documents) and seller bank accounts.
- Account deletion and retention (item 5).
- How to report content and block users.
- A contact email for privacy requests.

## 11. Share links (P2)

**Done.** The app builds with `WEB_APP_ORIGIN=https://www.gemworld.in`, so links are `https://www.gemworld.in/share/<token>` and the page shows the product without the app. They open the app once `assetlinks.json` (item 7) is live.

## 12. Gem Agent key, proxy and moderation (P1)

- **Done.** `POST /ai/agent/v1/chat/completions` is live and the app uses it (`GEM_AGENT_PROXY_AUTH=true`, `GEM_AGENT_BASE_URL=https://api.gemworld.in/api/v1/ai/agent/v1`). No OpenAI key ships in the app.
- Rotate the OpenAI key that shipped (masked) in earlier sideloaded test builds.
- Gem AI (`/ai-chat`, backend-side): run moderation on its output too.

## 13. Spotlight payments (decision)

Sellers pay for Spotlight placements through Razorpay inside the app. Physical goods are clearly exempt from Google Play Billing; paid in-app advertising placement is not clearly covered either way. Options:
- (a) Keep it; if Google objects, move the purchase to the website (allowed in India under alternative billing programs, with enrolment).
- (b) Hide the Spotlight purchase button in the Android build until Google confirms.

## 14. Uptime and access during review (P0)

- Keep the API, sockets and media CDN up during review (up to 7 days). Avoid maintenance windows.
- Do not geo-block non-Indian IPs on the API or website. Reviewers and Google's pre-launch test devices are often outside India. Check the WAF / Cloudflare rules.
- Media URLs must load: `diamondshow.s3…` returns 403 at the bucket root, which is fine, but object URLs must be public or signed.

## 15. Chat socket authentication (P0, privacy)

Checked live on 2 Dec 2026: `wss://api.gemworld.in/socket.io/` accepts a connection with no token or a bad token, and `CHAT_EVENT` `REGISTER_SOCKET` accepts any `userId` without an error. `SEND_MESSAGE` trusts the `fromId` in the message. So anyone who knows a user id can receive that user's incoming messages and send messages in their name.

Fix:
- Verify the GemWorld JWT on connect: `socket.handshake.auth.token` (raw token, no `Bearer `). Disconnect when it is missing or invalid.
- Take the user id from the verified token. Ignore `userId` in `REGISTER_SOCKET` and `fromId` in `SEND_MESSAGE`, or reject them when they don't match.
- Keep the room events (auctions, live shows) open to signed-out viewers only if they carry no private data.

**Live 2 Dec 2026** (backend): a token in `auth.token` binds the socket to its user; registering or sending as anyone else is refused with `SOCKET_USER_MISMATCH`. Token-less sockets still work until `SOCKET_REQUIRE_AUTH` is on.

**App 1.0.0+2**: the chat socket sends the access token as `auth.token` (no `Bearer `), registers as before, logs `ERROR` refusals, reconnects once with a newer stored token on `SOCKET_AUTH_REQUIRED`, reconnects whenever the token changes, and drops the socket on sign-out. Auction and live-show sockets send no token (not needed).

**Switch-on, 1–2 weeks after most users run 1.0.0+2** (Play Console > Statistics, by app version): add `SOCKET_REQUIRE_AUTH=true` to the server's `.env`, then run `pm2 restart be-ohana`. From then on, token-less chat events are refused with `SOCKET_AUTH_REQUIRED`, so builds older than 1.0.0+2 lose live chat (REST history still loads).
