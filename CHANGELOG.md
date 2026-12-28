# Changelog

All notable changes to the Kenal eKYC iOS SDK are documented here. It covers all three products of the Swift package: `KenalEkyc`, `KenalEkycPassport` and `KenalEkycNfc`.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versioning follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html). The iOS SDK has its own version numbers, separate from the Android SDK (`io.kenal:ekyc-core`).

---

## [1.2.0] - 2026-12-28

### Added

- Manual capture. While the document camera looks for the document it shows a "Capture manually" button. A tap switches to a shutter button, and the user takes the photo. There is no review screen: the photo gets the same checks as an automatic one, and a photo without the document, or one that is too small or the wrong shape, asks for a new photo with a message. On a two-sided card the back side opens on the shutter too, and later tries in the same session start on the shutter. With `enableDocumentLiveness: true` the camera stays on automatic capture.
  - `KenalEkycConfig.captureMode` (new enum `KenalEkycCaptureMode`, default `.auto`): `.manual` opens the camera on the shutter.
  - `KenalEkycConfig.manualSwitchButton` (default `true`): `false` hides the button.
- Automatic switch to manual capture, off by default: `KenalEkycConfig.enableManualCapture: true`. When the camera keeps seeing the document without locking on, or after a set time on one side, it offers "Switch to manual capture" (or, while the button shows, highlights it with a message). When alignment keeps failing, or photos in a row have no usable document, it switches by itself. `fallbackAssist` (`.relaxed`, `.balanced` default, `.strict`) sets how soon; `fallbackTriggers` (new struct `KenalEkycFallbackTriggers`) overrides single values, and `afterSeconds: 0` turns the timed offer off. `fallbackAssist` and `fallbackTriggers` are used only with `enableManualCapture: true`. `captureAbortsToManual` is accepted but has no effect in this version.
- Text keys `manualSwitchButtonLabel`, `manualCaptureInstruction`, `manualCaptureInstructionBack`, `manualCaptureButton` (the shutter's VoiceOver label), `photoCropFailedHint`, `manualOfferMessage`, `manualOfferButton` and `manualNudgeMessage`. English only: pass your own translations through `texts`.
- Diagnostics record which capture steps each side reached, manual capture offers and switches. No images or document data.
- Session mode: your server starts the session, and the app sends no API key. Your server calls `POST /v1/sdk/ekyc/start` with the API key and the user's details, then gives the app the reply's `validationId` and `token`. The app opens the SDK with `KenalEkycConfig(session: KenalEkycSession(validationId: validationId, token: token))`. The API key then never ships in your app, and you can change it without an app release. New public type `KenalEkycSession` and new config field `KenalEkycConfig.session`. `apiKey`, `refId`, `name` and `idNumber` now default to `""`, so a session-mode config sets none of them. Get a new session from your server for every start; never reuse one. `KenalEkyc.getStatus` still needs the API key: in session mode, look up results from your server. Setup: see the README, "Session mode".
- Key mode (no `session`) is unchanged: existing code compiles and runs as before.
- New error code `SDK_INVALID_CONFIG` (`isRetryable: false`): a config with `session` and a non-empty `apiKey`, or with a blank `validationId` or `token`. The flow ends before any network call; the SDK closes with no screen, then `onError` fires.

### Changed

- While the "Capture manually" button shows, or while `enableManualCapture` is on, finding no document in 60 s no longer ends the flow with `SDK_CAPTURE_FAILED`: the user can switch to the shutter or cancel. With `manualSwitchButton: false` and `enableManualCapture: false`, the 60 s limit stays.
- `KenalEkycConfig.init` has five new parameters with defaults; source compiles unchanged.

## [1.1.1] - 2026-12-24

### Fixed

- Passports with a barcode printed just above the two code lines at the bottom of the photo page could not be read on the phone and always ended on the error screen after three photos. They are now read.
- Closing the SDK while a photo was still being checked could end the next verification with an error.
- On some newer iPhones, iOS could close the app for using too much memory after several document photos in one app run. The SDK now frees the memory its photo checks and live detection use when each check ends and when the camera screen closes.

## [1.1.0] - 2026-12-14

### Added

- Passport chip (NFC) reading, in the new optional product `KenalEkycNfc` of the same package. Add it only if your passport workflows turn on chip verification; it works with `KenalEkycPassport`, and it brings `KenalEkyc` with it. Each workflow's NFC mode (Off, Optional or Required) is set on the server; the SDK never reads a chip on its own. After the passport photo passes, the SDK asks the user to hold the iPhone on the passport and reads the chip while Apple's NFC sheet shows. There is nothing to call in your code. Your app needs the NFC Tag Reading capability on its App ID, the entitlement `com.apple.developer.nfc.readersession.formats` with `TAG`, and two `Info.plist` keys: `NFCReaderUsageDescription`, and `com.apple.developer.nfc.readersession.iso7816.select-identifiers` with `A0000002471001`. Setup: see the README, "Passport chip (NFC)". Chip reading needs an iPhone 7 or later. The product depends on NFCPassportReader 3.0.1 (MIT), which brings OpenSSL (OpenSSL-Package 3.6.x, a signed dynamic framework with its own privacy manifest). The product adds about 6.4 MB to your app, most of it OpenSSL. Apps that do not add `KenalEkycNfc` get neither, and no CoreNFC.
  - Optional mode: the user can skip the chip step.
  - Required mode: new `onError` codes, each with `rejection` set and `isRetryable: false`. `SDK_NFC_READ_FAILED`: the chip could not be read and the user gave up. `SDK_NFC_UNAVAILABLE`: the device cannot read passport chips (an iPad, an iPhone before the iPhone 7, an app whose `Info.plist` lacks one of the two NFC keys, or an app without the NFC Tag Reading entitlement). `SDK_NFC_MODULE_MISSING`: your app does not include `KenalEkycNfc`.
  - Required mode on a device that cannot read chips, or in an app without the product: the SDK shows "This Phone Cannot Read Your Passport Chip" with a Close button instead of going on with the passport. Close ends with `SDK_NFC_UNAVAILABLE` or `SDK_NFC_MODULE_MISSING`.
  - When the chip does not accept the details read from the photo page, for example because the user holds a different passport, the SDK says so and asks for the same passport, instead of the general "Chip Not Read" message.
  - The chip prompt has a Cancel button, which ends the flow with `onCancelled`. Cancel on Apple's NFC sheet counts as a try and returns to the prompt.
  - Turn Required on only when every user's iPhone can read chips and your app includes `KenalEkycNfc`. Older SDK versions cannot pass a passport step set to Required: they end with `SERVER_MAX_RETRY_EXCEEDED`.
  - Differences from Android: iOS has no NFC switch, so there is no "Turn On NFC" screen. Without the NFC Tag Reading entitlement, iOS reports that the phone cannot read chips, so the SDK treats it like a phone without NFC: an Optional step skips the chip check, and a Required step shows the cannot-read screen and ends with `SDK_NFC_UNAVAILABLE`. The SDK log names the missing entitlement as a possible cause. If chips are never read, check the entitlement. Without the App ID capability, the app cannot be signed. The SDK reads the chip with NFCPassportReader, which checks the chip's files on the phone, so a chip with an unusual face image format can fail to read on iOS where Android reads it.
- Text keys for the chip screens and Apple's NFC sheet (defaults in `KenalEkycTextKeys`): `nfcPromptTitle`, `nfcPromptBody`, `nfcStartButton`, `nfcSkipButton`, `nfcReadingTitle`, `nfcReadingHold`, `nfcFailedTitle`, `nfcFailedBody`, `nfcAccessDeniedTitle`, `nfcAccessDeniedBody`, `nfcRetryButton`, `nfcGiveUpButton`, `nfcSkipInProgress`, `nfcSuccessTitle`, `nfcUnavailableTitle`, `nfcUnavailableBody`, `nfcUnavailableInProgress`, `nfcUnavailableCloseButton`. `nfcEnableSettingsButton` also exists, for Android, and is not used on iOS. The SDK has English text only: pass your own translations through `texts`.
- On-screen text you can replace through `texts`: `photoNoDocumentHint` (default "Could not detect your {{documentName}} in the photo. Please recapture."), `photoCaptureFailedHint` (default "We couldn't take the photo. Please try again.") and `photoProcessingErrorHint` (default "Something went wrong while processing your photo. Please try again.", for a photo the SDK could not process). The SDK has English text only: pass your own translations through `texts`.
- On-screen text you can replace through `texts`: `processingPhoto` (default "Processing your photo..."), shown on a processing screen when the SDK is still checking a document photo after "Captured!".

### Fixed

- A passport step in an app without `KenalEkycPassport` now ends with `SDK_PASSPORT_MODULE_MISSING` before the camera and before the camera permission prompt. Before, the camera started first, and when camera permission was refused, the flow ended with `SDK_CAMERA_PERMISSION_DENIED`.
- The document guide box now has the document's shape on every phone: a passport page for passports, an ID card for MyKad, MyPR and MyTentera. Before, the box shape changed with the screen size, so on some iPhones it did not match the document. Auto-capture now checks the document against the box as drawn, with the same small margin on every side; before, on tall phones, a document could sit well above or below the box and still be captured. On a short or wide screen the box is sized to fit the screen height.
- Document photos are no longer blurry on phones whose camera only focuses after a tap. The camera now focuses on the document in the guide box when it finds it, again when it moves closer or farther, and before the photo when focus has not settled. Users can also tap the preview to focus; a ring shows where.
- A document photo in which the SDK cannot find the document, for example because the card moved as the photo was taken, is no longer uploaded. The SDK deletes it and asks for the same side again (`photoNoDocumentHint`). Before, the whole photo was uploaded and the server rejected that side, which used one of the step's tries. Only a photo the SDK keeps is uploaded.
- When the camera fails to take the photo, for example because the user switched apps at that moment, the SDK now stays on the same side and asks again (`photoCaptureFailedHint`). Before, it moved on without that side's photo, and the verifying screen waited about 2.5 minutes, then ended with `SERVER_UNKNOWN`. After 3 failed photos in a row on one side, the SDK closes and `onError` fires with `SDK_CAPTURE_FAILED` (`isRetryable: true`).
- After the document photo is taken, the screen no longer says "Hold still..." while the SDK checks the photo. The flash and "Captured!" now come as soon as the photo is taken, and the check runs behind them. If the check takes longer, a "Processing your photo..." screen with a spinner follows, then the SDK moves on. If the check rejects the photo, the camera asks for it again as before; such a photo is never uploaded.
- Internal fixes to the step flow and to photo clean-up, with no change to the API.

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
