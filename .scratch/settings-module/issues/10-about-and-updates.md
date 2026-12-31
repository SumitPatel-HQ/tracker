# 10 · S13 — About & Updates

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Show the installed build and provide a user-initiated update check through its delivery channel.

## What to build

Exactly two page rows, **Current application version** and **Check for updates**.

## Functional requirements

Read installed Android package metadata dynamically through a narrow platform adapter; display version name and build code when available. The verified distribution today is a privately shared APK and the GitHub repository currently has no published releases. A private build without an approved destination reports that no update channel is configured. For a later APK build with an approved HTTPS release destination, hand off to Android’s browser on tap and let the distribution page show available releases. Do not guess from source metadata, scrape, poll or report a comparison the app did not perform. A Google Play build needs a confirmed listing and a Play listing handoff; a future native update flow is a separate release-channel decision. Handle launch failure in the existing action row or a message. Distribution config belongs to the build.

## UI/UX requirements

Version is read-only. Show only the two requested rows. Use a short unavailable status or message when needed. Move the existing license access to Local Tools if required by distribution notices.

## Acceptance criteria

Test version display with injected metadata and verify it on installed Android builds with differing version codes. Check app behavior with an approved destination, no configured channel, and a failed launch. The page contains exactly two rows. Verify the release manifest still omits Internet permission.

For product acceptance, verify a successful handoff from an installed Android build to the approved release destination. The no-channel state covers unavailable behavior only.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md). A live update destination is blocked pending distribution/channel confirmation; build-local version and truthful unavailable behavior are executable now.

## Out of scope

Tutorials, donations, changelog, network logs, support links, license controls on this page, background network, downloads and installation.

## Parallel execution readiness

Own the About page, platform adapter and its tests. Integrator serializes activity registration or Local Tools compatibility if necessary.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).
- [Android package metadata](https://developer.android.com/reference/android/content/pm/PackageInfo) · [Android browser intents](https://developer.android.com/guide/components/intents-common#Browser) · [Play update channel](https://developer.android.com/guide/playcore/in-app-updates) · [Project release listing](https://github.com/SumitPatel-HQ/tracker/releases)

## Comments
