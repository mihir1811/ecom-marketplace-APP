# Play Store screenshots

Output: `docs/release/play_store/screenshots/01_hero.png` … `08_agent.png` (1080×1920, 24-bit PNG, no alpha).

Each slide is a real screen from the release web build, shown in a phone frame on the noir/champagne brand background with a serif headline. Most slides also float an enlarged crop of that same screen. The headline copy follows Play metadata policy: no "best", "#1", "top" or emoji, and no third-party brand logos.

## Regenerate

```bash
npm install                                   # puppeteer-core, uses installed Chrome
flutter build web --release --dart-define-from-file=.env   # from a clean checkout of main

# 1. capture screens (393×852 @3x = 1179×2556). Disable Git Bash path mangling.
#    step syntax after the route: |~dy scroll, |tX,Y tap (CSS px), |wMS wait
MSYS_NO_PATHCONV=1 node tool/store_screenshots/capture.js build/web tool/store_screenshots/raw \
  home=/ home3=/|~1500 diamonds=/diamonds gemstones=/gemstones jewelry=/jewelry \
  learn=/learn/diamonds pd=/jewelry/listing|t105,360|w3000 agent=/|t196,800|w3000

# 2. compose (edit headlines, phone position and callout crops in slides.json)
node tool/store_screenshots/compose.js tool/store_screenshots/slides.json tool/store_screenshots/raw \
  assets/fonts docs/brand/gemworld-mark-white.svg build/store_screenshots
```

Callout `crop` is `[x, y, w, h]` in capture pixels (1179×2556), `scale` sizes it on the 1080×1920 slide. `ONLY=03_diamonds` renders one slide. The compose step writes PNGs with alpha. Convert them to RGB before uploading, because Play rejects alpha.

Live data changes: re-check every capture for seller test listings, empty states or foreign currency before you upload.
