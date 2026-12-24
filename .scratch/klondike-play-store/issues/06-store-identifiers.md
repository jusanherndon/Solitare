# What bundle ID and application ID does v1 use?

Type: grilling
Status: resolved

Shared with [What bundle ID and application ID does v1 use?](../klondike-app-store/issues/05-store-identifiers.md) — one reverse-DNS id for both stores; claim and resolve both together.

The Flutter prototype currently uses `com.solitare.klondike_table` with a TODO to pick a unique application ID (`src/solitaire-collection-flutter/android/app/build.gradle.kts`).

## Question

What bundle ID (Apple) and application ID (Play) does **Solitaire Collection** use?

Decide the reverse-DNS string (and Apple SKU if it should differ from the bundle ID). It must be unique, stable, and suitable to ship — not a prototype leftover unless that leftover is intentionally the shipping id. The id is for the collection app, not a Klondike-only package. Record the iOS SKU (internal, not customer-visible) if it is not the same string.

Play: the package name is **fixed** once the first artifact is uploaded (closed-test AAB counts). Lock this before [Can we run the closed test and apply for production?](issues/11-run-closed-test-apply-production.md).

Do not enroll or upload in this ticket.

## Answer

**Solitaire Collection** is a new app. Apple bundle ID and Play application ID are both `com.solitare.solitaire_collection`. The iOS SKU is the same string. The leftover Klondike ids `com.solitare.klondikeTable` and `com.solitare.klondike_table` are not the shipping ids.
