---
name: Bul-Getir
description: Campus lost-and-found for iPhone that stands beside Apple's own Find My, Reminders and Wallet.
colors:
  campus-blue: "#2563EB"
  campus-blue-pressed: "#1D4FC4"
  campus-blue-wash: "#E8EFFD"
  lost-ember: "#C2410C"
  lost-ember-wash: "#FFF0E5"
  found-teal: "#0E7490"
  found-teal-wash: "#E2F5F9"
  returned-green: "#15803D"
  returned-green-wash: "#E6F5EB"
  match-indigo: "#4F46E5"
  match-indigo-wash: "#EEEFFE"
  danger-red: "#DC2626"
  danger-red-wash: "#FDECEC"
  toggle-green: "#34C759"
  grouped-gray: "#F2F2F7"
  plain-white: "#FFFFFF"
  ink: "#000000"
  secondary-ink: "#6B6B70"
  tertiary-ink: "#9C9CA1"
  placeholder-ink: "#737378"
  hairline: "#C6C6C8"
  system-fill: "#78788033"
  tertiary-fill: "#7676801F"
  photo-placeholder: "#E9E9EE"
  incoming-bubble: "#E9E9EB"
  count-badge-red: "#FF3B30"
typography:
  large-title:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "34px"
    fontWeight: 700
    lineHeight: 1.206
    letterSpacing: "0.37px"
  title1:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "28px"
    fontWeight: 700
    lineHeight: 1.214
    letterSpacing: "0.36px"
  title2:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "22px"
    fontWeight: 700
    lineHeight: 1.273
    letterSpacing: "-0.26px"
  title3:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "20px"
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: "-0.45px"
  headline:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "17px"
    fontWeight: 600
    lineHeight: 1.294
    letterSpacing: "-0.43px"
  body:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.294
    letterSpacing: "-0.43px"
  callout:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.3125
    letterSpacing: "-0.31px"
  subheadline:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.333
    letterSpacing: "-0.23px"
  footnote:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "13px"
    fontWeight: 400
    lineHeight: 1.385
    letterSpacing: "-0.08px"
  caption1:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1.333
    letterSpacing: "0px"
  caption2:
    fontFamily: "SF Pro (system), -apple-system"
    fontSize: "11px"
    fontWeight: 400
    lineHeight: 1.182
    letterSpacing: "0.06px"
rounded:
  tile-icon: "7px"
  radiusSm: "8px"
  radius: "10px"
  radiusLg: "14px"
  bubble: "18px"
  capsule: "999px"
spacing:
  xxs: "2px"
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
  xxl: "32px"
  page: "16px"
  thumb: "80px"
  minTap: "44px"
components:
  button-filled:
    backgroundColor: "{colors.campus-blue}"
    textColor: "{colors.plain-white}"
    typography: "{typography.headline}"
    rounded: "{rounded.radiusLg}"
    height: "50px"
  button-filled-disabled:
    backgroundColor: "{colors.system-fill}"
    textColor: "{colors.tertiary-ink}"
  button-gray:
    backgroundColor: "{colors.tertiary-fill}"
    textColor: "{colors.campus-blue}"
    typography: "{typography.headline}"
    rounded: "{rounded.radiusLg}"
    height: "50px"
  button-plain:
    textColor: "{colors.campus-blue}"
    typography: "{typography.body}"
    height: "44px"
  capsule-chip:
    backgroundColor: "{colors.tertiary-fill}"
    textColor: "{colors.ink}"
    typography: "{typography.subheadline}"
    rounded: "{rounded.capsule}"
    padding: "0 14px"
    height: "34px"
  capsule-chip-selected:
    backgroundColor: "{colors.campus-blue}"
    textColor: "{colors.plain-white}"
  search-field:
    backgroundColor: "{colors.tertiary-fill}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.radius}"
  grouped-cell:
    backgroundColor: "{colors.plain-white}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.radius}"
    padding: "10px 14px 10px 16px"
  status-text-lost:
    textColor: "{colors.lost-ember}"
    typography: "{typography.footnote}"
  status-text-found:
    textColor: "{colors.found-teal}"
    typography: "{typography.footnote}"
  status-text-returned:
    textColor: "{colors.returned-green}"
    typography: "{typography.footnote}"
  match-banner:
    backgroundColor: "{colors.grouped-gray}"
    textColor: "{colors.match-indigo}"
    typography: "{typography.headline}"
    rounded: "{rounded.radiusLg}"
    padding: "12px"
  item-row-thumb:
    backgroundColor: "{colors.photo-placeholder}"
    rounded: "{rounded.radiusSm}"
    size: "80px"
  message-bubble-mine:
    backgroundColor: "{colors.campus-blue}"
    textColor: "{colors.plain-white}"
    typography: "{typography.body}"
    rounded: "{rounded.bubble}"
    padding: "7px 12px"
  message-bubble-theirs:
    backgroundColor: "{colors.incoming-bubble}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.bubble}"
    padding: "7px 12px"
---

# Design System: Bul-Getir

<!-- Recorded from the shipped Flutter build (app/lib, Dec 2026). Token source of truth: app/lib/core/theme/app_theme.dart (AppPalette, AppText, Gap). Frontmatter carries light-appearance values; dark values live in .impeccable/design.json colorMeta. The Turkish course-facing companion is docs/gorsel-kimlik.md. -->

## Overview

**Creative North Star: "The Native Neighbor"**

Bul-Getir is built to sit on the home screen next to Find My, Reminders and Wallet and not look like a guest. It speaks the platform's own vocabulary (system backgrounds, inset grouped lists, 0.5 pt hairlines, SF Pro text styles, Cupertino navigation and sheets) and adds exactly one opinion of its own: a single campus blue for every interactive element. Everything else that carries color carries meaning: ember for Lost, teal for Found, green for Returned, and indigo held back for the one moment the product is remembered by, the match.

Density comes from Turkish listing apps (Sahibinden, letgo): the Lost and Found tabs are flat, photo-first rows with 80 pt thumbnails, not airy cards. Craft comes from Apple: optical alignment of section headers to cell text, tap targets never under 44 pt, separators that start at the text column, and a full dark appearance tuned for contrast rather than inverted. Daylight outdoor use on campus makes the light appearance primary.

The world rejects two category defaults: the "startup template" (custom display font, shadowed cards, mascot) and the "government office" (gray forms, cold and bureaucratic). It is also not childish, not ornamental.

**Key Characteristics:**
- System-native chrome: large titles that collapse on scroll, translucent nav and tab bars, Cupertino alerts and action sheets.
- One interactive color (campus blue); semantic colors appear only inside tags, icons and the match surfaces.
- Flat: no card shadows, no glass panels, depth by tonal layering only.
- SF Symbols line icons (CupertinoIcons) at one weight, extended by four hand-drawn glyphs at the same stroke.
- Illustrations are an empty-state, onboarding and match-moment device only, with a defined slot system and icon fallbacks.

## Colors

A quiet iOS system neutral set carrying one confident blue and four meaning colors, used as text color only; the soft washes survive only as the new-match row highlight.

### Primary
- **Campus Blue** (#2563EB; dark #4A8CFF): the only interactive color. Nav bar actions, text buttons, the selected tab, links, focus border, cursor. Pressed state Campus Blue Pressed (#1D4FC4; dark #6FA3FF); wash Campus Blue Wash (#E8EFFD; dark #14264A).
- **Campus Blue Fill** (#2563EB in both appearances): every filled surface that carries white text (filled button, your own message bubble, selected chip, interim logo). Kept at #2563EB in dark because #4A8CFF fails 4.5:1 under white.

### Secondary (semantic, tags and icons only)
- **Lost Ember** (#C2410C on #FFF0E5; dark #FF9F0A on #3A2510): the "Kayıp" tag and its magnifier icon.
- **Found Teal** (#0E7490 on #E2F5F9; dark #5AC8E0 on #0F2E36): the "Bulundu" tag and its archive-box icon.
- **Returned Green** (#15803D on #E6F5EB; dark #30D158 on #10301B): the "Teslim edildi" tag only.

### Tertiary
- **Match Indigo** (#4F46E5 on #EEEFFE; dark #8E8BFF on #221F4D): reserved for the match banner, the match screen, the "%NN benzer" tag, a highlighted new-match row, and match notifications.

### Neutral
- **Grouped Gray** (#F2F2F7; dark #000000): backgrounds of grouped screens (Profile, Settings, forms, match, detail).
- **Plain White** (#FFFFFF; dark #000000): flat-list screens (Lost, Found, Messages, Notifications). Also the grouped cell (dark cell #1C1C1E, elevated #2C2C2E).
- **Ink** (#000000; dark #FFFFFF), **Secondary Ink** (#6B6B70; dark #A1A1A8, 5.1:1 on white), **Tertiary Ink** (#9C9CA1; dark #6E6E74), **Placeholder Ink** (#737378; dark #8E8E94).
- **Hairline** (#C6C6C8; dark #38383A): 0.5 pt separators.
- **System Fills** (#787880 at 20% / 16%; #767680 at 12%, higher alpha in dark): search field, gray button, unselected chip, pressed cell.
- **Danger Red** (#DC2626 on #FDECEC; dark #FF453A): destructive rows, field errors, failed sends.
- **Toggle Green** (#34C759; dark #30D158): switch track only.

### Named Rules
**The One Blue Rule.** Anything you can tap that is not a semantic tag is Campus Blue. No second interactive hue, no colored buttons per feature.

**The Meaning-Only Rule.** Ember, teal, green and indigo never decorate. They appear only on the tag, icon or surface that names their state, and Lost/Found is always carried by icon and label text as well as color.

**The Indigo Is Earned Rule.** Indigo appears only when the matcher has produced a match. If a screen shows indigo without a match on it, it is wrong.

## Typography

**Display / Body / Label Font:** SF Pro, the system family (no bundled font, no `fontFamily` override anywhere). The brand wordmark "Bul-Getir" is SF Pro Bold at Title 1; there is no logotype face.

The ramp is Apple's Dynamic Type set with Apple's tracking, so text reads exactly as it does in system apps.

### Hierarchy
- **Large Title** (700, 34/41, +0.37): tab and top-level screen titles (Kayıp, Bulundu, Profil, Mesajlar), collapsing into the nav bar.
- **Title 1** (700, 28/34): wordmark; match percentage on the match screen.
- **Title 2** (700, 22/28): in-screen headings on detail views.
- **Title 3** (600, 20/25): empty-state titles, match headline, the banner's percentage (bumped to 700).
- **Headline** (600, 17/22): listing titles in rows, nav bar titles, button labels, match banner title.
- **Body** (400, 17/22): cell titles, form fields, message text, plain text buttons.
- **Callout** (400, 16/21): secondary paragraphs.
- **Subheadline** (400, 15/20): place names, message previews, cell subtitles, chip labels (500, 600 when selected).
- **Footnote** (400, 13/18): relative dates, grouped section headers (Turkish-uppercased) and footers, field help and errors.
- **Caption 1** (400, 12/16): dense tag labels (600).
- **Caption 2** (400, 11/13): tab-bar and count badges.

### Named Rules
**The System Ramp Rule.** Every text style comes from `AppText`; no ad-hoc sizes. Weight carries hierarchy before size does.

**The Turkish Upper Rule.** Uppercase is only ever produced with `trUpper` (i to İ, ı to I), and only for grouped section headers, the iOS convention.

## Layout

- **Edge margin:** 16 pt (`Gap.page`) on every screen; grouped sections inset 16 pt each side.
- **Spacing scale:** 2, 4, 8, 12, 16, 20, 32 pt. 12 pt is the in-row rhythm (thumb padding, thumb-to-text gap); 20 pt separates grouped sections; 32 pt pads empty states horizontally.
- **Listing row:** 80 pt thumbnail, 12 pt vertical padding, title (2 lines max) / 3 pt / place with 13 pt pin / 8 pt / tag + relative date. The hairline starts at the text column, not the screen edge.
- **Grouped list:** header and footer text are shifted 12 pt so they align with cell text (16 + 16 = 32 pt); separators start at 62 pt when a tile icon is present.
- **First viewport (Lost/Found):** Large title, count line, iOS search field, horizontally scrolling capsule chips (Filtre, a 0.5 pt divider, then categories), match banner when present, then dense rows. Up to three nav-bar actions (map, bell, blue plus); the primary action lives in the nav bar, never a floating button.
- **Tab bar:** Kayıp / Bulundu / Profil, translucent, 26 pt icons.
- **Bottom action bar:** forms and match pin their actions to a bar with a 0.5 pt top hairline over the grouped background, safe-area aware.
- **Tap targets:** 44 pt minimum everywhere; chips get 5 pt invisible tap padding to reach 44.
- iPhone portrait only; no breakpoints.

## Elevation & Depth

Flat. Depth is expressed by tonal layering (grouped gray under white cells; in dark, black under #1C1C1E under #2C2C2E) and by the system's own translucency on nav, tab and bottom bars (backgrounds at 94 to 96% opacity). No component in the build declares a shadow.

**Shadow Vocabulary:** none in use. Native Cupertino alerts and action sheets bring their own platform rendering.

### Named Rules
**The No Lift Rule.** Cards, rows, banners and buttons sit flat on their background. Elevation is a background-tone change, never a drop shadow.

## Shapes

Gently rounded, platform-consistent corners on a small fixed set:
- 7 pt: Settings-style tile icons (29 pt squares).
- 8 pt: listing thumbnails, tooltips.
- 10 pt: grouped sections, cells, search field, text fields.
- 14 pt: buttons, match banner, sheets, dialogs, snack bars, large photos on the match screen.
- 18 pt: message bubbles, with a 6 pt tail corner on the last bubble of a run.
- Full capsule: chips and count badges. Circles: avatars, illustration fallbacks.
- App icon / in-app logo: continuous superellipse at 22.5% of its size.

Borders are rare: 0.5 pt hairlines for separators, a 0.5 pt outline only on unselected chips laid over the map, a 1.5 pt Campus Blue (or Danger) border on a focused (or invalid) field.

## Components

### Buttons
Character: iOS's three button kinds, nothing invented.
- **Filled:** Campus Blue Fill, white Headline, 50 pt tall, 14 pt radius. Disabled: system fill with tertiary ink.
- **Gray:** tertiary fill with Campus Blue Headline, no border (used as the secondary action beside a filled one).
- **Plain:** Campus Blue Body text, 44 pt target (tertiary actions like "Aynı eşya değil").
- Press feedback is a fill highlight, no ripple (`NoSplash`).

### Chips (CapsuleChip)
Character: the category filter, thumb-sized and scrollable. 34 pt capsule, tertiary fill, 17 pt glyph in secondary ink, Subheadline 500 label. Selected: Campus Blue Fill with white text (600) and white glyph. Pressed: 55% opacity over 120 ms; color change animates 180 ms ease-out. The "Filtre" chip carries a white count badge when filters are active.

### Inputs
- **Search:** native Cupertino search field on tertiary fill, Body text, 10 pt radius.
- **Text fields:** filled with the cell color, no border at rest, 16 x 13 pt padding, 10 pt radius; focus 1.5 pt Campus Blue; error 1 pt Danger with Footnote message.

### Navigation
- **LargeTitlePage / InlinePage:** Cupertino sliver nav bars, large title collapses on scroll, pull-to-refresh, background matched to the page at 94%. Nav icon buttons are 44 pt with 24 pt Campus Blue icons and an optional red count badge.
- **Tab bar:** Cupertino, active Campus Blue, inactive gray, filled icon variants on the active tab, unread badge on Profil.

### Grouped Lists (GroupedSection / GroupedTile)
Character: iOS Settings. Inset sections on grouped gray, white cells, uppercase Footnote headers, Footnote footers, chevrons on tappable rows, right-aligned value text, red count badges. **TileIcon:** a 29 pt square with 7 pt corners and an 18 pt white glyph on a system-hued fill, exactly as in iOS Settings.

### Listing Row (ItemCard)
Character: Sahibinden density, iOS manners. 80 pt photo (or neutral placeholder with the item's glyph), Headline title, pin + place in Subheadline secondary ink, then one Footnote meta line: the type in its semantic color and semibold, a middle dot, the relative date ("Kayıp · Dün"). In the single-type Kayıp and Bulundu tabs the type is omitted because the tab already says it. Returned items dim the photo to 50% and lead the meta line with "Teslim edildi" in green. A new-match row is highlighted with the Match Indigo wash until opened. Photo transitions to the detail screen with a Hero.

### Status text (no tags)
Character: status is typography, not a sticker. Kayıp, Bulundu, Teslim edildi and %NN benzer are plain text in their semantic color at weight 600, with no container, no wash and no icon, joined to neighbouring metadata with " · " (`MarkedText` in `badges.dart`). Tinted pills with a leading icon were removed in the redesign review because they read as template- and AI-generated UI.

### Match Banner (signature)
Character: the moment the product is remembered by, impossible to miss and impossible to confuse with an ad. Sits at the top of the list, 16 pt inset, on a neutral surface like the iOS "finish setting up" cell (Grouped Gray; dark #1C1C1E), 14 pt radius, 12 pt padding: two overlapping 40 pt thumbnails (the one with a real photo in front; a photo-less back thumbnail is a plain tertiary-fill square, no glyph) with a 2 pt ring in the surface color, Headline title in indigo with no icon, item and place in Subheadline, the percentage in Title 3 bold indigo, and a tertiary chevron. Indigo lives in the text, not the surface. It stays until opened.

### Match Screen
The two listings side by side on grouped gray, each under its type in semantic-color text, with the percentage (Title 1, indigo, a short scale-in) between them and no icon; a "Neden benzer?" grouped section explains the reasons; filled "Mesaj gönderin" plus gray and plain secondary actions in the bottom action bar.

### Message Bubbles
iOS Messages: yours in Campus Blue Fill with white Body text, theirs in system gray (#E9E9EB; dark #26262A); 18 pt radius with a 6 pt tail corner; 2 pt between bubbles in a run, 10 pt between runs; max 75% width. Pending shows "Gönderiliyor…" in Caption 1; a failed send shows a Danger retry row.

### Empty States and Illustration Slots
Centered column: illustration (132 pt tall) or 52 pt icon, 16 pt gap, Title 3 title, Subheadline secondary message, optional action 20 pt below. Illustrations load from `assets/illustrations/<slot>.png` (all 12 shipped: Recraft V4.1 vector output, background stripped and fills snapped to the palette by `app/tool/illustration_palette.py`). If a file is ever absent, the same slot renders a fallback: a circle at 62% of the height, filled with the semantic tint at 12% (or tertiary fill), holding the slot's glyph at 46% of the circle in that tint. No code change is needed when art arrives.

The twelve slots (`Illustrations` enum): onboarding_lost, onboarding_found, onboarding_match (the style anchor), empty_lost, empty_found, empty_search, empty_messages, empty_notifications, empty_tags, empty_favorites, match, tag_found. None are generated yet; prompts and model choices are recorded in `docs/gorsel-uretim-promptlari.md`.

Illustration style, when produced: flat vector in the restraint of Apple's system illustrations; geometric shapes, two flat tones per object, light from upper left; no outlines, gradients, texture, 3D, clay or gloss; no people, hands, faces, text, letters or logos; strict palette blue #2563EB, indigo #4F46E5, orange #F28C38, teal #1FA2C4, green #34C759, gray #8E8E93, light gray #D1D1D6, off-white #F2F2F7, ink #1C1C1E with at most three accents; one centered object group at about 70% of the frame; a flat #E5E5EA ellipse contact shadow; transparent background that works in both appearances.

### App Logo
`AppLogo` shows `assets/illustrations/logo.png` in a superellipse (22.5% radius): a white single-piece glyph, a map pin whose head is a magnifier lens, on full-bleed #2563EB. Source: `app/assets/branding/icon.svg`, which also produces the iOS and Android app icons. If the file is missing, the fallback mark is a white filled map pin on Campus Blue Fill.

### Avatars
iOS Contacts monogram: circle with a top-to-bottom gray gradient (#A5ABB8 to #858994), white semibold initials at 40% of the size, Turkish-uppercased.

### Dialogs and Sheets
Native `CupertinoAlertDialog` and `CupertinoActionSheet` only, "Vazgeç" as cancel, destructive actions in system red. Bottom sheets: grouped background, drag handle, 14 pt top corners. Snack bars: floating dark (#1C1C1E at 95%) with white Subheadline, 14 pt radius.

### Icons
One dictionary, `AppIcons`, maps every use to a CupertinoIcons symbol at one line weight; filled variants only for the active tab and solid states. Four missing categories (key, wallet, t-shirt, backpack) are hand-drawn paths (`CustomGlyph`, source `app/tool/glyphs.py`) scaled to 86% of the box to match SF Symbols' optical size. Photo-less listings show the item's glyph, chosen from title keywords.

## Do's and Don'ts

### Do:
- **Do** take every color from `AppPalette.of(context)` and every text style from `AppText`.
- **Do** use Campus Blue (#2563EB / #4A8CFF) for every interactive element, and Campus Blue Fill (#2563EB) under white text in both appearances.
- **Do** carry Lost/Found as a word in its semantic color and weight 600 (never color alone), inline in the meta line, without a container or icon.
- **Do** reserve Match Indigo (#4F46E5 / #8E8BFF) for match surfaces only.
- **Do** keep the primary action in the nav bar (blue plus) and pin form actions to the bottom action bar.
- **Do** use native Cupertino navigation, alerts, action sheets, search field and list sections before building a custom equivalent.
- **Do** keep tap targets at 44 pt or more and separators at 0.5 pt starting at the text column.
- **Do** ship every illustration slot with its glyph fallback and gate entrance motion on Reduce Motion.

### Don't:
- **Don't** add drop shadows, glass panels or decorative gradients to cards, rows, banners or buttons (the No Lift Rule); the only gradients are the native-style monogram avatar and a legibility scrim over detail photos.
- **Don't** bundle a custom font or set `fontFamily`; SF Pro is the brand face.
- **Don't** use Material icons or icon glyphs from other sets; extend `AppIcons` or `CustomGlyph` at the same stroke.
- **Don't** introduce a floating action button; the FAB theme in `app_theme.dart` is unused scaffolding, not a component.
- **Don't** put illustrations in lists, forms or detail screens; they belong to empty states, onboarding and the match moment.
- **Don't** draw people, hands, faces, text or mascots in illustrations or the logo.
- **Don't** use semantic colors decoratively, or indigo anywhere a match is not present.
- **Don't** add eyebrow/kicker labels above titles; the only uppercase text is the grouped section header.
- **Don't** put status in tinted pills, pair a status word with a decorative icon, or use sparkles anywhere (icons, illustrations, motion); sparkles read as an "AI feature". The match icon is `arrow_right_arrow_left`.
