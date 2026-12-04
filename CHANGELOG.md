# Changelog

All notable changes to the Kenal eKYC iOS SDK are documented here. It covers both products of the Swift package: `KenalEkyc` and `KenalEkycPassport`.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versioning follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html). The iOS SDK has its own version numbers, separate from the Android SDK (`io.kenal:ekyc-core`).

---

## [Unreleased]

## [1.0.0] - 2026-12-04

### Added

- First public release, as a prebuilt binary through Swift Package Manager.
- **`KenalEkyc`**:
  - Document capture with on-device detection and classification for MyKad, MyPR, MyTentera and passport. Document photos are captured at up to 12 MP (4032x3024), so iPhones with a 48 MP camera do not send 48 MP photos.
  - AWS Face Liveness. The face check uses an AWS login sent by the Kenal server. It never asks Amplify Auth for a login, so it never uses your app's own Amplify session. When the server sends no login, the SDK gets one from AWS Cognito itself (from `cognitoIdentityPoolId`).
  - When the face check cannot start, or its connection to AWS drops during the check, the liveness screen shows a message and a Retry button. Amplify reports both cases the same way. The screen's close (X) button ends the flow with `onCancelled`, and so does closing the face check itself; `onError` is not called. A Retry within 90 seconds does not use up one of the step's tries when the SDK could not get a login. In every other case Retry starts a new liveness session, which uses one try.
  - Callbacks `onCompleted`, `onCancelled`, `onExpired`, `onError` and `onAttemptFailed`.
  - `getStatus`, to look up the result of a verification.
  - Network timeouts: a document upload that times out, or a start call with no answer after 30 s, ends with `onError` code `NETWORK_TIMEOUT` (`isRetryable: true`).
  - Connection notice: when an upload has run for 10 seconds, or the SDK's connection check fails twice in a row, a toast slides down at the top of the screen for about 4 seconds, then shrinks to a small icon in the bottom left corner until the connection is fine again. The toast may cover the close button for those few seconds; one tap on it (or a swipe up) shrinks it to the icon at once. A tap on the icon shows the toast again. No screen content moves. Not shown on the face check or the document type picker. Turn it off with `showConnectionNotice: false` in `KenalEkycConfig`; the connection check still runs.
  - Device time check. The SDK compares the phone's clock with the server's clock on each server answer. When they differ by more than 1 minute (ahead or behind), the flow ends: right after start, before any scanning, or at the next step if the gap shows up later. The SDK closes with no screen, then `onError` fires with `SDK_DEVICE_TIME_WRONG` (`isRetryable: false`); `onExpired` does not fire. Ask the user to turn on automatic date and time, then start again.
  - Session diagnostics, on by default (`enableDiagnostics: false` turns them off): the step timeline, network health and errors, with names, ID numbers, images and tokens removed on the device. They also report upload sizes and bytes sent, when the connection notice showed, the connection type, and how far off the clock was when the device time check stops a flow. The SDK needs no extra permission or `Info.plist` key for this. The connection check also runs with diagnostics off; it sends no key, token or user data.
  - On-screen text you can replace through `texts`, including `slowConnectionNotice`, `uploadConnectionError`, `deviceTimeMessage`, `livenessStartFailed` (default "Couldn't start the face check. Switch network and try again.") and `errorRetryButton` (default "Retry").
- **`KenalEkycPassport`**: the optional passport MRZ models (about 70 MB). Without it, a passport workflow ends in `onError` with `SDK_PASSPORT_MODULE_MISSING` before the camera opens.
- Requires iOS 15.1 or later and Xcode 26.2 or later. Dependency versions are pinned exactly (listed in the README).
- ONNX Runtime 1.24.2 comes from `unbraided-ai/onnxruntime-swift-package-manager`, our copy of Microsoft's package. Only the download location of its binary files changed. Microsoft's repository went offline in November 2026.
