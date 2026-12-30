# Google Drive Setup Guide: implementation plan

Resumable task. Read this file, `GOOGLE_DRIVE_GUIDE_PROGRESS.md` and `GOOGLE_DRIVE_GUIDE_TEST_REPORT.md` first.

## What the app really does (source of truth for the guide)

| Topic | Actual behaviour | Where |
|---|---|---|
| Sign-in flow | Google popup (`initCodeClient`, `ux_mode: popup`); the code is exchanged with redirect URI `postmessage` | `google_code_client_web.dart`, `GoogleDriveGateway.java` |
| Callback URL | **None.** Register the *Authorized JavaScript origin* instead | `application.properties` (`google.drive.oauth.allowed-origins`) |
| OAuth client | Saved **per organization** (Client ID + encrypted secret), not once for the whole app | `GoogleDrivePlatformConfigService.java` |
| Scope | Only `https://www.googleapis.com/auth/drive.file` (no `openid` / `email`) | same |
| Where to connect | Competition form, "Google Drive for video uploads" (there is no Settings > Storage Integration screen) | `google_drive_upload_section.dart` |
| Who can connect | Users with `MENU_COMPETITIONS` who belong to an organization; web app only | `GoogleDriveAccessGuard.java` |
| Stored in Drive | Participant **MP4 videos** (max 500 MB). Photos stay on the app server | `ParticipantVideoService.java` |
| Disconnect | Files are never deleted; revokes access; refused while a competition uses the account | `GoogleDriveConnectionService.java` |

`yoga-app-backend/certs/README-google-drive.md` describes an older flow and is not a source.

## Design

- One content source: `lib/data/guides/` (bilingual) drives screens, search, progress and the PDF.
- Screens: `lib/presentation/screens/help/google_drive_guide/`.
- Entry points: Settings > "Google Drive Guide" tab, and a "Setup guide" link in the competition form's Drive section.
- Section A: anyone who can connect Drive (`MENU_COMPETITIONS`). Section B, the 13-step start-to-finish setup (listed first): `APPLICATION_ADMIN`, `ORG_ADMIN`, `BRANCH_ADMIN` (shown as "Super Admin") and `SUPER_ADMIN`.
- PDF: `pdf` + `printing`. The `pdf` package cannot shape Tamil, so syllables are pre-shaped into
  `YogaGuideTamil` (see `tool/google_drive_guide/build_tamil_font.py`).
- Images: real app captures with demo data, plus original labelled illustrations of Google pages.
- No backend changes.

## Phases

1. Analysis  2. Fonts  3. Content model  4. Images  5. Screens  6. PDF  7. Tests, web build, PDF rendering check
