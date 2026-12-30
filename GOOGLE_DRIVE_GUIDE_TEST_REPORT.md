# Google Drive Setup Guide: test report

29 December 2026, Flutter 3.35.6, Windows 10, Chrome.

| Check | Result |
|---|---|
| New guide tests (`test/google_drive_guide`) | 36 passed |
| All Flutter tests | 92 passed, 1 failed. The failure, `test/widget_test.dart`, was there before (`dart:html`) |
| `flutter analyze` | 736 existing findings, same number as before; none in the guide |
| Web release build (`main.dart`, `main_prod.dart`) | Passed |
| Guide in Chrome against demo data | 12 of 12 checks passed |
| Backend Drive tests (backend not changed) | 68 passed |
| Full Android build | Fails, as before the guide (`dart:html`) |
| Guide-only Android app (`guide_preview.dart`) | Builds; opens on a Pixel 7 emulator; Download opens the share sheet with `Google_Drive_Complete_Setup_Guide.pdf` |

## Covered by the guide tests

Two sections with 13 (first-time setup) and 7 steps; setup steps in working order; every picture exists; both languages complete; no e-mail address or secret in the text; only the `drive.file` permission; visibility by role, also through search; next, previous, finish and return; stored progress; language; search; expand and collapse; copy; full-screen picture and zoom; PDF success, failure and cancelled share; every page at 320, 360, 600, 820 and 1440 px in both languages.

## Covered in Chrome

Settings tab, PDF download, step pages, full-screen picture, phone width, Google Cloud section hidden from another role, tab hidden without the competition permission, guide opened from the competition form without losing typed text, no page errors.

## PDF

| File | Pages | Pictures |
|---|---|---|
| `Google_Drive_Complete_Setup_Guide.pdf` | 41 | 34 |
| `Google_Drive_User_Guide.pdf` | 17 | 11 |
| `Google_Cloud_Admin_Guide.pdf` | 29 | 23 |

The page counts are the same in Tamil and English. Every page of all six files was rendered and checked by script: A4, page numbers, nothing outside the page, real Tamil in the text layer, embedded fonts, links. The pages of the new and changed steps were also read by eye in the new version; the other pages were read by eye in the version before it.

Found and fixed: boxes split across two pages, headings left alone at the bottom, nearly empty pages, a setup screenshot too small to read.

## Not tested

- A real Google sign-in: no test account was available. App screenshots use demo data, and Google screens are illustrations marked as examples.
- iPhone and a physical Android phone.
- The content of the file shared from Android. The emulator crashed (the computer was low on memory) before it could be copied. The same code produced the checked web PDF.
