# Map: Post Klondike Solitaire to Google Play

## Destination

**Solitaire Collection** listed once and downloadable on Google Play as a free, no-account, no-ads English phone app. Klondike is the variant you can play at that listing.

## Notes

- Domain: Klondike. Read `CONTEXT.md`. In-app features and look live in `src/solitaire-collection-flutter` — do not invent Game rules or table chrome here.
- Privacy-policy tickets are **shared** with [Post Klondike Solitaire to the App Store](../klondike-app-store/map.md): one live URL. Claim and resolve both maps’ privacy tickets together; do not publish twice.
- Passion project; the owner is new to app development. Flutter (`src/solitaire-collection-flutter`). Store name: **Solitaire Collection** ([Solitaire Collection](../solitaire-collection/map.md)). Local debug APKs are already possible; Play wants an **Android App Bundle**, not that APK. Flutter 3.47.2 already targets API 36; the remaining store-binary gap is **upload-key signing**, not an SDK bump.
- This map includes enrollment, hosting the privacy policy, listing assets, closed testing, and the store build. Task tickets do that work. Do not implement the Game here.
- Skills: `/research`, `/grilling`, `/prototype` as the ticket type requires.

## Decisions so far

- [Publish the Klondike Solitaire privacy policy on GitHub Pages](issues/01-publish-privacy-policy-pages.md) — Live HTML at `https://jusanherndon.github.io/Solitare/privacy/`, from `Solitare/privacy/index.html` in `jusanherndon/jusanherndon.github.io`.
- [Update jusanherndon.github.io for the Klondike privacy policy link](issues/02-update-personal-github-pages.md) — Homepage links to that privacy policy. Old project, resume, and contact links are gone.
- [What copy goes on the App Store and Play listings?](issues/03-store-listing-copy.md) — Store name **Solitaire Collection**. Play short names the collection and Klondike. Full description keeps the Klondike rules. Support `jherndon111@gmail.com` + privacy URL. Category Game/Card.
- [What do Apple and Google require to list a free no-account phone game?](https://github.com/jusanherndon/Solitare/issues/5) — Public privacy policy (listing + in-app), Data safety “no collection / no sharing,” IARC questionnaire, 512 icon + 1024×500 feature graphic + ≥2 screenshots; personal accounts created after 13 Nov 2023 need 12 closed testers for 14 days before production; new apps on or after 31 Aug 2026 must target API 36. Findings: `docs/research/store-listing-requirements.md`.
- [What privacy policy does Klondike Solitaire publish, and where is it hosted?](https://github.com/jusanherndon/Solitare/issues/9) — GitHub Pages at `https://jusanherndon.github.io/Solitare/privacy/`; app name **Solitaire Collection** by Justin Herndon; no off-device personal data; About-screen link; contact jherndon111@gmail.com.
- [What exact Play Console closed-testing steps does a personal account need before production?](issues/08-play-closed-testing.md) — Closed track only (not internal/open); 12 testers must opt in via the Published link (list/group invite is not enough); 14-day clock is per tester from opt-in, opt-out restarts that person, replacing testers does not reset everyone; then Dashboard → Apply for production. Findings: `docs/research/play-closed-testing.md`.
- [How do we produce a Play Android App Bundle from this Flutter project?](issues/09-flutter-play-aab.md) — `flutter build appbundle` (release) → `build/app/outputs/bundle/release/`. Flutter 3.47.2 already targets API 36. You create an upload keystore; Play holds the app signing key. Prototype debug signing cannot ship. Findings: `docs/research/flutter-play-aab.md`.
- [What bundle ID and application ID does v1 use?](issues/06-store-identifiers.md) — `com.solitare.solitaire_collection` on Apple and Play. New app; not the leftover Klondike ids.

## Not yet specified

- Exact IARC and Data safety form clicks at Console time (declare no collection / no sharing from the requirements research)
- Whether listing screenshots should wait on start/settings screens
- CI for store builds

## Out of scope

- In-app features, table look, start/settings/About contents
- Apple App Store listing, Apple Developer Program — [Post Klondike Solitaire to the App Store](../klondike-app-store/map.md)
- Other variants, including Spider — each a later map ([Solitaire Collection](../solitaire-collection/map.md)). This map does not build them
- Accounts, ads, IAP, draw-three, house rules
- Tablet / TV / Wear / Automotive storefronts and languages other than English
- Designed for Families badge unless [Does Play list Klondike Solitaire as including children?](issues/05-play-target-audience-children.md) opts into children as a target audience
