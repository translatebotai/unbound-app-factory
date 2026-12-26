# JARVIS Android

Native Kotlin + Jetpack Compose AI chat client.

## Build
Open this folder in Android Studio (Hedgehog or newer), allow Gradle sync, then run:
`./gradlew assembleDebug`

## Provider compatibility
The current networking layer uses the OpenAI-compatible Chat Completions API:
`https://YOUR_PROVIDER/v1/chat/completions`
Enter the base URL ending in `/v1` (not the full endpoint), API keys and model IDs.

## Current implementation notes
- Provider settings and keys are stored locally with Preferences DataStore.
- Sequential failover tries each configured key and model, then moves to the next enabled provider.
- Round Robin rotates the first key per request.
- The selected provider/model is updated after a successful fallback and shown in the header; a snackbar announces the switch.
- Images/files can be selected through Android pickers. The current chat request serializes text only; binary vision/document upload is not yet implemented.
- Camera preview capture is supported; persistent camera-file capture and image payload upload are not included.
- Streaming token-by-token output is not implemented; responses are displayed as a complete answer.
- API keys are stored locally but are not encrypted with Android Keystore in this initial project.

This project is a functional starter implementation, not a guarantee of zero bugs on every device/provider. Test with your provider's documented endpoint and model IDs before production release.


## Fix update
- Added the Kotlin serialization compiler plugin required by the `@Serializable` provider models used by Preferences DataStore.
- Reworked the top app bar so the model selector is centered independently of the left title and right overflow menu.
- Provider persistence failures are caught and surfaced as a message rather than silently terminating the save coroutine.
