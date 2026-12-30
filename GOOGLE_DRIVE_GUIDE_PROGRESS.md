# Google Drive Setup Guide: progress

Updated 29 December 2026. All phases are finished; the open points are at the end.

| Phase | State |
|---|---|
| 1. Analysis of the existing Drive integration | Done |
| 2. Shared guide content (Tamil and English) | Done |
| 3. Tamil font for the PDF | Done |
| 4. Pictures: 8 app screenshots, 21 illustrations | Done |
| 5. Screens, Settings tab, link in the competition form | Done |
| 6. PDF download (complete, user, Google Cloud) | Done |
| 7. PDF page-by-page check | Done |
| 8. Tests, web build, browser check | Done |
| 9. Android | Guide-only app tested; the full app does not compile (see below) |

## Added on 29 December 2026: start-to-finish setup

- The Google Cloud section is now one 13-step guide: Google account and Drive, project, Drive API, sign-in settings, OAuth client, saving it in the app, connecting, testing. It is listed first for admins.
- Fixed: `BRANCH_ADMIN` ("Super Admin"), which every newly registered organization gets, could not see this section.

## Where things are

| What | Where |
|---|---|
| Text, FAQ, checklist, links (used by the app and the PDF) | `lib/data/guides/` |
| Who sees the Google Cloud section | `googleDriveGuideAdminRoles` in `lib/data/guides/google_drive_guide_content.dart` |
| Screens | `lib/presentation/screens/help/google_drive_guide/` |
| PDF | `lib/core/utils/guide_pdf/` |
| Pictures | `assets/images/google_drive_guide/` |
| Finished PDFs | `docs/google_drive_guide/ta/` and `docs/google_drive_guide/en/` |
| Tests | `test/google_drive_guide/` |
| Scripts | `tool/google_drive_guide/` |

## Changing the guide later

1. Edit the text in `lib/data/guides/`. The app and the PDF both change.
2. If an app screen changed, build the web app and run `capture_app.cjs`; for a Google illustration, run `illustrations.cjs`. Each script explains its command in its first lines.
3. Run `flutter test test/google_drive_guide`.
4. Write new PDFs with `export_pdf_test.dart` and check them with `check_pdf.py`.

## Open points

- Connect one real Google account on the live site. Google's current documentation says the popup sign-in uses the page's own address as `redirect_uri`, while the backend sends `postmessage`. This cannot be tested without a real account.
- The full Android app does not compile because several existing files import `dart:html`. This was so before the guide.
- `certs/README-google-drive.md` in the backend describes an older sign-in method and the wider `drive` permission.
