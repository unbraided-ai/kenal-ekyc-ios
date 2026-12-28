# Kenal eKYC iOS SDK

Identity verification for iOS apps: ID document capture with on-device detection, AWS Face Liveness, and the verification result from the Kenal eKYC service.

This package is a prebuilt binary of the SDK, under the MIT licence. Downloads are on the [Releases](https://github.com/unbraided-ai/kenal-ekyc-ios/releases) page. More about Kenal eKYC: [kenal.io](https://kenal.io).

The iOS SDK has its own version numbers, separate from the Android SDK (`io.kenal:ekyc-core`). This README is for version 1.2.0.

## Requirements

- iOS 15.1 or later.
- Xcode 26.2 or later.
- Swift Package Manager. There is no CocoaPods build.
- A real iPhone for the camera and the face check. Simulator builds compile, but the flow cannot run there.
- For passport chip reading: an iPhone 7 or later, and the NFC Tag Reading capability on your App ID (see [Passport chip (NFC)](#passport-chip-nfc)).

## Install in Xcode

1. File > Add Package Dependencies.
2. Enter `https://github.com/unbraided-ai/kenal-ekyc-ios`.
3. Dependency rule: "Up to Next Major Version" from `1.2.0`.
4. Add the product `KenalEkyc` to your app target.

Passport workflows also need the product `KenalEkycPassport` from the same package. Add it to your app target only if you use passport workflows. It holds the passport MRZ models and adds about 70 MB to your app.

Xcode downloads the passport zip (about 131 MB) once when it resolves the package, even when your app does not add `KenalEkycPassport`. Swift Package Manager does this for every binary in a package. Apps without the product stay small: only the products you add go into your app.

Passport workflows that read the passport chip (NFC) also need the product `KenalEkycNfc`, with `KenalEkycPassport`. Add it only if your workflows turn on chip verification, and set up your app as in [Passport chip (NFC)](#passport-chip-nfc). It adds about 6.4 MB to your app (NFCPassportReader and OpenSSL). Apps without it get no NFCPassportReader, no OpenSSL and no CoreNFC. `KenalEkycNfc` brings `KenalEkyc` with it, so an app that adds `KenalEkycNfc` does not need to add `KenalEkyc` as well.

The first build asks you to trust and enable a build plugin from `aws-sdk-swift`, which Amplify uses. For command-line and CI builds, pass `-skipPackagePluginValidation` to `xcodebuild`.

## Install from Package.swift

For a Swift package that depends on the SDK, for example a wrapper package for a cross-platform framework:

```swift
.package(url: "https://github.com/unbraided-ai/kenal-ekyc-ios", .upToNextMajor(from: "1.2.0"))
// target dependency:
.product(name: "KenalEkyc", package: "kenal-ekyc-ios")
```

## Pinned dependencies

The SDK binary is compiled against these exact versions. Swift Package Manager adds them to your app:

| Package | Version |
|---|---|
| `https://github.com/unbraided-ai/onnxruntime-swift-package-manager` | 1.24.2 |
| `https://github.com/aws-amplify/amplify-swift` | 2.64.0 |
| `https://github.com/aws-amplify/amplify-ui-swift-liveness` | 1.5.2 |
| `https://github.com/AndyQ/NFCPassportReader` | 3.0.1 (only with `KenalEkycNfc`) |

NFCPassportReader (MIT) brings `https://github.com/krzyzanowskim/OpenSSL-Package` at any 3.6.x version. OpenSSL comes as a signed binary framework with its own privacy manifest. Only apps that add `KenalEkycNfc` get either.

If your app also uses any of these packages, it must use these versions. Amplify 2.64.0 also needs `swift-log` below 1.17.0. The face check signs in to AWS with its own login, never with your app's Amplify Auth session.

`unbraided-ai/onnxruntime-swift-package-manager` is our copy of Microsoft's ONNX Runtime package 1.24.2. Microsoft's repository went offline in November 2026. The copy is unchanged except for where it downloads its two binary files, and those files match the checksums in Microsoft's 1.24.2 release. If your app also uses ONNX Runtime through Swift Package Manager, use this package.

## App setup

### Info.plist

Add both keys:

- `NSCameraUsageDescription`, for example "Camera access is needed to scan your ID card and check your face."
- `NSSpeechRecognitionUsageDescription`. Amplify Face Liveness links Apple's Speech framework, and App Store Connect rejects uploads without this key (ITMS-90683). The SDK never uses speech recognition, so the text can say so.

### Portrait lock

The SDK keeps its screens in portrait. Add this to your app delegate:

```swift
import KenalEkyc
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        KenalOrientationLock.supportedOrientations(for: window)
    }
}
```

In a SwiftUI app, attach it with `@UIApplicationDelegateAdaptor(AppDelegate.self)`. Without the hook the flow still works, but it can rotate.

### ONNX Runtime build phase

ONNX Runtime's embedded framework has no `MinimumOSVersion`, so App Store uploads fail with ITMS-90360 (microsoft/onnxruntime#27396). Add this Run Script phase as the last build phase of your app target. Set the phase's Shell to `/bin/bash`, and set "User Script Sandboxing" to No for that target:

```bash
# Adds MinimumOSVersion to ONNX Runtime's embedded framework (App Store check ITMS-90360,
# microsoft/onnxruntime#27396). Run after the frameworks are embedded.
set -euo pipefail
FW="${TARGET_BUILD_DIR}/${FRAMEWORKS_FOLDER_PATH}"
for name in onnxruntime onnxruntime_extensions; do
  plist="${FW}/${name}.framework/Info.plist"
  [ -f "$plist" ] || continue
  /usr/libexec/PlistBuddy -c "Delete :MinimumOSVersion" "$plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :MinimumOSVersion string ${IPHONEOS_DEPLOYMENT_TARGET}" "$plist"
  if [ "${CODE_SIGNING_ALLOWED:-NO}" = "YES" ] && [ -n "${EXPANDED_CODE_SIGN_IDENTITY:-}" ]; then
    /usr/bin/codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY}" --preserve-metadata=identifier "${FW}/${name}.framework"
  fi
done
```

## Quick start

There are two ways to start a flow:

- **Session mode (recommended).** Your server starts the session with your API key and gives the app only the session. The app holds no API key, so the key never ships in your app, and you can change the key without an app release.
- **Key mode.** The app passes your API key to the SDK, which starts the session itself.

Call `KenalEkyc.start` from the main thread.

### Session mode

1. Your server calls `POST /v1/sdk/ekyc/start` on the Kenal API (`https://dev.kenal.io/api` for sandbox, `https://api.kenal.io` for production) with the `x-api-key` header and a JSON body with `RefID` and the details your workflow needs (`Name`, `IDNumber`, `DocIssueCountry`, `ArmyNumber`).
2. Your server sends the reply's `data.validationId` and `data.token` to the app.
3. The app opens the SDK with them:

```swift
import KenalEkyc

@MainActor
func startVerification(validationId: String, token: String) {
    let config = KenalEkycConfig(
        session: KenalEkycSession(validationId: validationId, token: token),
        environment: .sandbox
    )
    KenalEkyc.start(
        config: config,
        onCompleted: { result in print("Completed", result.validationId, result.status) },
        onCancelled: { print("Cancelled") },
        onError: { error in print("Error", error.code, error.message) },
        onExpired: { print("Session expired") }
    )
}
```

- Get a new session from your server for every start, right before you open the SDK. Never reuse one: after `onCompleted`, `onExpired`, `onCancelled`, `onError` or an app restart, get a new one.
- In session mode, leave `apiKey`, `refId`, `name` and `idNumber` unset: your server sends the details in its start call. A config with `session` and an `apiKey`, or with a blank `validationId` or `token`, ends with `onError(SDK_INVALID_CONFIG)` before any network call.
- Set `environment` to the server that started the session (`.sandbox` or `.production`). A production session opened with the default `.sandbox` environment fails on the first call.
- The token is a credential for this one verification. Send it only to the signed-in user, over HTTPS, and do not log it.
- Protect your start endpoint with your own user login and a rate limit: anyone who can call it can start sessions that use your credit.
- The token works for 60 minutes after your server's start call. A token that is too old or damaged ends the flow with `onExpired`. A token for another `validationId` ends it with `onError(SERVER_UNAUTHORIZED)`.
- `KenalEkyc.getStatus` needs the API key, so in session mode look up results from your server, or use the result callback your server gets.

### Key mode

```swift
import KenalEkyc

@MainActor
func startVerification(apiKey: String) {
    let config = KenalEkycConfig(
        apiKey: apiKey,
        refId: "your-reference-id",
        name: "Name as on the ID",
        idNumber: "ID number",
        environment: .sandbox
    )
    KenalEkyc.start(
        config: config,
        onCompleted: { result in print("Completed", result.validationId, result.status) },
        onCancelled: { print("Cancelled") },
        onError: { error in print("Error", error.code, error.message) },
        onExpired: { print("Session expired") }
    )
}
```

### Both modes

- The SDK presents its own full-screen flow. It shows no result screens: when the flow ends, it closes and your app shows the result from the callback.
- `onAttemptFailed` is optional. It fires after each failed try that the user can retry in the same session.
- If your app is killed during a flow, no callback fires. Save each `validationId` you get: from the result in `onCompleted`, or from the `KenalEkycRejection` in `onAttemptFailed`. Look up a saved one with `KenalEkyc.getStatus(validationId:apiKey:environment:)` in key mode, or from your server in session mode. In key mode, before the first try ends, the app has no `validationId`. In session mode your server has it from its start call.
- Manual capture: while the camera looks for the document it shows a "Capture manually" button that opens a shutter for the rest of the step. `captureMode: .manual` opens every camera visit on the shutter, `manualSwitchButton: false` hides the button, and `enableManualCapture: true` turns on the automatic switch (the camera offers the shutter, or switches by itself, when it cannot lock on). `fallbackAssist` (`.relaxed`, `.balanced`, `.strict`) sets how soon, and `fallbackTriggers` overrides single values; both are used only with `enableManualCapture: true`. While the button shows, or while `enableManualCapture` is on, finding no document in 60 s does not end the flow; with `manualSwitchButton: false` and `enableManualCapture: false` it ends with `SDK_CAPTURE_FAILED` after 60 s. With `enableDocumentLiveness: true` the camera stays on automatic capture.
- When the connection is poor, the SDK shows a short notice at the top of the screen that shrinks to a small icon. Turn it off with `showConnectionNotice: false` in `KenalEkycConfig`; the SDK still checks the connection.
- If the face check cannot start (for example on a network that blocks AWS), the SDK keeps its face check screen open with a message and a Retry button, and no callback fires. Closing that screen ends with `onCancelled`.
- In key mode, `name` and `idNumber` can be empty strings (`""`) when the workflow's MyKad, MyPR or MyTentera step has Autofill From OCR on. The server then reads them from the front of the card and uses those values instead.
- Use `.sandbox` while you integrate and `.production` for live use.
- Never put API keys in source control.

## Phone clock and SDK_DEVICE_TIME_WRONG

The SDK compares the phone's clock with the server's clock on each answer from the server. If they differ by more than 1 minute (the phone is ahead or behind):

- Right after start, the SDK closes before the camera opens. The flow ends.
- If the gap shows up later (for example the user changed the clock), the flow ends at the next step.
- Once the SDK has closed, `onError` fires with `SDK_DEVICE_TIME_WRONG` and `isRetryable: false`. `onExpired` does not fire. The SDK shows no screen for this: show your own, and ask the user to turn on automatic date and time, then start a new flow. For example, title "Check your phone's date and time" and the message `The date and time on your phone do not match the current time. Turn on automatic date and time in your phone settings, then start again.` (the default `deviceTimeMessage` text, which is `error.message`; replace it through `texts`).

A phone within 1 minute of the server runs as before, and session expiry is unchanged. The gap is measured with the network time allowed for, so a slow connection never makes a correct clock look wrong.

## Passport and SDK_PASSPORT_MODULE_MISSING

Passport workflows need the `KenalEkycPassport` product. Without it:

- A passport step ends in `onError` with the code `SDK_PASSPORT_MODULE_MISSING`, before the camera opens.
- An auto-detect step ends with the same error once the captured document is classified as a passport.

Other document types work without it.

## Passport chip (NFC)

Some passport workflows also read the passport's chip. Each workflow's NFC mode (Off, Optional or Required) is set on the server; the SDK never reads a chip on its own. After the passport photo passes, the SDK asks the user to hold the iPhone on the passport, and Apple's NFC sheet shows while the chip is read. There is nothing to call in your code.

### Setup

1. Add the products `KenalEkycNfc` and `KenalEkycPassport` to your app target. `KenalEkycNfc` brings `KenalEkyc` with it.
2. In your Apple Developer account, turn on the NFC Tag Reading capability for your app's App ID. It needs an explicit App ID (not a wildcard) and a paid Apple Developer Program membership.
3. In Xcode, Signing & Capabilities, add Near Field Communication Tag Reading. Your entitlements file then has:

   ```xml
   <key>com.apple.developer.nfc.readersession.formats</key>
   <array>
       <string>TAG</string>
   </array>
   ```

   Keep only `TAG`; if Xcode adds other values, remove them.
4. Add both keys to your `Info.plist`:

   ```xml
   <key>NFCReaderUsageDescription</key>
   <string>NFC is used to read the chip in your passport.</string>
   <key>com.apple.developer.nfc.readersession.iso7816.select-identifiers</key>
   <array>
       <string>A0000002471001</string>
       <string>A0000002472001</string>
       <string>00000000000000</string>
   </array>
   ```

   The list must include `A0000002471001`, the passport chip's application.

Chip reading needs an iPhone 7 or later; iPads and older iPhones cannot read passport chips. If either `Info.plist` key is missing, the SDK treats the iPhone as one that cannot read chips and writes the reason to its log. Without the NFC Tag Reading entitlement, iOS reports that the phone cannot read chips, and the SDK treats it like a phone without NFC: an Optional step skips the chip check, and a Required step shows the cannot-read screen and ends with `SDK_NFC_UNAVAILABLE`. The SDK then logs a warning that names the missing entitlement as a possible cause. The App ID capability is needed to sign the app at all. If chips are never read, check the entitlement first.

### Optional and Required

- Optional: the user can skip the chip step. On a phone or in an app that cannot read chips, an Optional step skips the chip step silently.
- Required: the chip must be read. Otherwise `onError` fires with one of these codes, with `rejection` set and `isRetryable: false`: `SDK_NFC_READ_FAILED` (the chip could not be read and the user gave up), `SDK_NFC_UNAVAILABLE` (the device cannot read passport chips), `SDK_NFC_MODULE_MISSING` (your app does not include `KenalEkycNfc`).
- On a device that cannot read chips, or in an app without `KenalEkycNfc`, a Required step shows "This Phone Cannot Read Your Passport Chip" with a Close button instead of going on with the passport. On a passport step this comes before the camera opens. Close ends with `SDK_NFC_UNAVAILABLE` or `SDK_NFC_MODULE_MISSING`.
- Turn Required on only when every user's iPhone can read chips and your app includes `KenalEkycNfc`. SDK 1.0.0 cannot pass a passport step set to Required: it ends with `SERVER_MAX_RETRY_EXCEEDED`.

When the chip does not accept the details read from the photo page, for example because the user holds a different passport, the SDK says so and asks for the same passport. The chip prompt has a Cancel button, which ends the flow with `onCancelled`. The texts of the chip screens and of Apple's NFC sheet are `nfc` keys in `KenalEkycTextKeys`; replace them through `texts`. iOS has no NFC switch, so `nfcEnableSettingsButton` is not used.

## Privacy

The SDK sends to the Kenal eKYC service:

- photos of the ID document;
- for passports, the MRZ text and an image of the MRZ;
- when a workflow reads the passport chip (`KenalEkycNfc`), the chip's files as read: the holder's details stored in the chip (such as name, document number, nationality and birth date, and any other details the chip holds), the face image, and the chip's signature data;
- in key mode, your API key and the name, ID number and other details you pass in `KenalEkycConfig`, including `refId`. In session mode the app sends no API key, and no name or ID number: your server sends them in its start call. The app sends only the session token with each request.

The face check runs through AWS Face Liveness, which sends face video from the camera to AWS.

Diagnostics are on by default: the SDK reports the step timeline, network health and errors for the session, with names, ID numbers, images and tokens removed on the device. They also include the device model, iOS version, screen size and your app version, the connection type (Wi-Fi, mobile data, wired, other or none), the size of each upload and the bytes sent, and when the connection notice showed. When the SDK stops a flow because the phone's clock is wrong, they also include how far off the clock was (one number, in milliseconds). For each passport photo, they include which read produced the MRZ lines, and on a failed read the number of lines and their lengths (never the text). They also record which capture steps each side reached (document found, guide box locked, photo taken, photo accepted or rejected and why, a manual capture offer, and a switch to manual capture with its reason). Never images or document data. Turn them off with `enableDiagnostics: false`.

`KenalEkyc.framework` includes a privacy manifest (`PrivacyInfo.xcprivacy`). It covers the passport chip's details, which can include an address and a phone number. It also covers the face video that Face Liveness sends to AWS: Amplify's own manifest declares no collected data.

## Signature

The XCFrameworks are signed by Unbraided AI Sdn Bhd. Xcode shows the signer when you select the XCFramework in the project navigator. If a later version is unsigned or signed by another team, Xcode stops the build. Do not use that version: email support@kenal.io.

## More

- Changes in each version: [CHANGELOG.md](CHANGELOG.md).
- Support: email support@kenal.io. Include the SDK version and, for an error, its `traceId`.
- Licence: MIT, see [LICENSE](LICENSE).
