import '../models/setup_guide_models.dart';
import 'google_drive_guide_cloud.dart';
import 'google_drive_guide_organization.dart';

/// Web addresses the backend accepts for Google sign-in. Mirrors the default of
/// `google.drive.oauth.allowed-origins` in the backend's application.properties.
const List<String> googleDriveProductionOrigins = [
  'https://yogacompetition.in',
  'https://d1fl9gr1w0091l.cloudfront.net',
];

/// Origins to register as "Authorized JavaScript origins": the site the reader
/// is on (when it is a website) first, then the production addresses.
List<String> googleDriveOrigins([Uri? base]) {
  final uri = base ?? Uri.base;
  final isWeb = (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
  return {if (isWeb) uri.origin, ...googleDriveProductionOrigins}.toList();
}

/// Roles that see the first-time setup. The Google sign-in client is saved per
/// organization, so the organization's own admins need it. Registering an
/// organization creates an ORG_ADMIN and a BRANCH_ADMIN ("Super Admin").
const Set<String> googleDriveGuideAdminRoles = {'APPLICATION_ADMIN', 'ORG_ADMIN', 'BRANCH_ADMIN', 'SUPER_ADMIN'};

bool canSeeGoogleCloudGuide(String? role) =>
    googleDriveGuideAdminRoles.contains((role ?? '').trim().toUpperCase().replaceAll(' ', '_'));

const SetupGuide googleDriveSetupGuide = SetupGuide(
  title: GuideText(en: 'Google Drive Setup Guide', ta: 'Google Drive அமைப்பு வழிகாட்டி'),
  description: GuideText(
    en: 'Learn how to connect your organization\'s Google Drive step by step.',
    ta: 'உங்கள் organization-இன் Google Drive-ஐ படிப்படியாக இணைப்பது எப்படி என்று அறியுங்கள்.',
  ),
  userSection: googleDriveUserSection,
  adminSection: googleDriveAdminSection,
  faq: [
    GuideTopic(
      GuideText(en: 'Do participants need a Google account?', ta: 'போட்டியாளர்களுக்கு Google account தேவையா?'),
      GuideText(
        en: 'No. They upload in the app and the app saves the video in the organization\'s Drive.',
        ta: 'தேவையில்லை. அவர்கள் app-இல் upload செய்வார்கள்; app அதை organization-இன் Drive-இல் சேமிக்கும்.',
      ),
    ),
    GuideTopic(
      GuideText(en: 'Which files are stored in Google Drive?', ta: 'எந்த file-கள் Google Drive-இல் சேமிக்கப்படும்?'),
      GuideText(
        en: 'Participant videos in MP4 format, up to 500 MB each. Photos, brochures and certificates stay on the application server.',
        ta: 'போட்டியாளர்களின் MP4 வீடியோக்கள், ஒவ்வொன்றும் 500 MB வரை. Photo, brochure, certificate ஆகியவை application server-இல் இருக்கும்.',
      ),
    ),
    GuideTopic(
      GuideText(en: 'Do I connect again for every competition?', ta: 'ஒவ்வொரு competition-க்கும் மீண்டும் இணைக்க வேண்டுமா?'),
      GuideText(
        en: 'You do not sign in again. Choose the connected account and click Use Existing Google Drive.',
        ta: 'மீண்டும் sign in செய்யத் தேவையில்லை. இணைக்கப்பட்ட account-ஐ தேர்வு செய்து Use Existing Google Drive-ஐ click செய்யவும்.',
      ),
    ),
    GuideTopic(
      GuideText(en: 'Can I rename or move the folder in Google Drive?', ta: 'Google Drive-இல் folder பெயரை மாற்றலாமா, நகர்த்தலாமா?'),
      GuideText(
        en: 'Yes. The app finds its folders by their Google ID, not by name. Do not delete them.',
        ta: 'செய்யலாம். App தனது folder-களை பெயரால் அல்ல, Google ID மூலம் கண்டறியும். ஆனால் delete செய்ய வேண்டாம்.',
      ),
    ),
    GuideTopic(
      GuideText(en: 'Can I connect from the mobile app?', ta: 'Mobile app-இல் இருந்து இணைக்க முடியுமா?'),
      GuideText(
        en: 'No. Use the web app in a browser to connect. You can read this guide and download the PDF anywhere.',
        ta: 'முடியாது. இணைக்க browser-இல் web app-ஐ பயன்படுத்தவும். இந்த வழிகாட்டியைப் படிக்கவும் PDF download செய்யவும் எங்கும் முடியும்.',
      ),
    ),
  ],
  troubleshooting: [
    GuideTopic(
      GuideText(en: 'The Google window does not open', ta: 'Google window திறக்கவில்லை'),
      GuideText(
        en: 'The browser blocked the pop-up, or an ad blocker stopped Google sign-in. Allow pop-ups for the site, turn off the ad blocker for it, and click Continue with Google again.',
        ta: 'Browser pop-up-ஐ தடுத்திருக்கலாம், அல்லது ad blocker Google sign-in-ஐ நிறுத்தியிருக்கலாம். இந்த site-க்கு pop-up அனுமதி கொடுத்து, ad blocker-ஐ off செய்து, மீண்டும் Continue with Google-ஐ click செய்யவும்.',
      ),
    ),
    GuideTopic(
      GuideText.same('Error 400: origin_mismatch'),
      GuideText(
        en: 'The web address of the app is not registered in the OAuth client. Open Google Auth Platform > Clients, open your client, and add the exact address under Authorized JavaScript origins. Changes can take from 5 minutes to a few hours.',
        ta: 'App-இன் web முகவரி OAuth client-இல் பதிவு செய்யப்படவில்லை. Google Auth Platform > Clients-இல் உங்கள் client-ஐ திறந்து, Authorized JavaScript origins-இல் சரியான முகவரியைச் சேர்க்கவும். மாற்றம் நடைமுறைக்கு வர 5 நிமிடம் முதல் சில மணி நேரம் ஆகலாம்.',
      ),
    ),
    GuideTopic(
      GuideText.same('Error 400: redirect_uri_mismatch'),
      GuideText(
        en: 'This app uses Google\'s pop-up sign-in and has no callback URL. First check Authorized JavaScript origins. If the error stays, add the same address (without a path) under Authorized redirect URIs too, wait a few minutes and try again.',
        ta: 'இந்த app Google-இன் pop-up sign-in-ஐ பயன்படுத்துகிறது; callback URL கிடையாது. முதலில் Authorized JavaScript origins-ஐ சரிபார்க்கவும். பிழை தொடர்ந்தால், அதே முகவரியை (path இல்லாமல்) Authorized redirect URIs-இலும் சேர்த்து, சில நிமிடம் கழித்து முயற்சிக்கவும்.',
      ),
    ),
    GuideTopic(
      GuideText.same('Access blocked / Error 403: access_denied'),
      GuideText(
        en: 'The Google Cloud app is in Testing and this account is not a test user. Open Google Auth Platform > Audience and click Publish app, or add the account under Test users.',
        ta: 'Google Cloud app Testing நிலையில் உள்ளது; இந்த account test user-ஆக சேர்க்கப்படவில்லை. Google Auth Platform > Audience-இல் Publish app-ஐ click செய்யவும், அல்லது Test users-இல் account-ஐ சேர்க்கவும்.',
      ),
    ),
    GuideTopic(
      GuideText(en: '"Reconnect needed" every seven days', ta: 'ஒவ்வொரு ஏழு நாட்களுக்கும் "Reconnect needed"'),
      GuideText(
        en: 'Google ends sign-ins after seven days while the app is in Testing. Publish the app (step 7 of the start-to-finish guide), then reconnect once.',
        ta: 'App Testing நிலையில் இருக்கும்போது, ஏழு நாட்களில் Google sign-in-ஐ முடித்துவிடும். App-ஐ publish செய்து (Start-to-finish வழிகாட்டி, படி 7), ஒருமுறை reconnect செய்யவும்.',
      ),
    ),
    GuideTopic(
      GuideText.same('"The Google Drive API is not enabled"'),
      GuideText(
        en: 'Enable Google Drive API in the same Google Cloud project that holds the OAuth client. Wait a few minutes and try again.',
        ta: 'OAuth client உள்ள அதே Google Cloud project-இல் Google Drive API-ஐ enable செய்யவும். சில நிமிடம் கழித்து மீண்டும் முயற்சிக்கவும்.',
      ),
    ),
    GuideTopic(
      GuideText.same('"Google did not grant offline access"'),
      GuideText(
        en: 'Open myaccount.google.com/permissions with that Google account, remove this app\'s access, then click Continue with Google again.',
        ta: 'அந்த Google account-இல் myaccount.google.com/permissions-ஐ திறந்து, இந்த app-இன் access-ஐ நீக்கவும். பிறகு மீண்டும் Continue with Google-ஐ click செய்யவும்.',
      ),
    ),
    GuideTopic(
      GuideText(en: '"You signed in as ... but this connection belongs to ..."', ta: '"You signed in as ... but this connection belongs to ..." என்ற செய்தி'),
      GuideText(
        en: 'Reconnect needs the same Google account as before. Choose that account, or use Connect Another Google Drive to add a different one.',
        ta: 'Reconnect செய்ய முன்பு பயன்படுத்திய அதே Google account தேவை. அந்த account-ஐ தேர்வு செய்யவும், அல்லது வேறு account சேர்க்க Connect Another Google Drive-ஐ பயன்படுத்தவும்.',
      ),
    ),
    GuideTopic(
      GuideText(en: 'Google access is rejected after changing the Client secret', ta: 'Client secret மாற்றிய பிறகு Google access மறுக்கப்படுகிறது'),
      GuideText(
        en: 'Save the new secret in the app: Manage > Change Google sign-in. Then reconnect the Google account. Disable the old secret in Google Cloud only after that works.',
        ta: 'App-இல் புதிய secret-ஐ சேமிக்கவும்: Manage > Change Google sign-in. பிறகு Google account-ஐ reconnect செய்யவும். அது வேலை செய்த பிறகே Google Cloud-இல் பழைய secret-ஐ disable செய்யவும்.',
      ),
    ),
  ],
  checklist: [
    GuideText(en: 'The Google sign-in window opens.', ta: 'Google sign-in window திறக்கிறது.'),
    GuideText(en: 'The intended Google account can be selected.', ta: 'தேவையான Google account-ஐ தேர்வு செய்ய முடிகிறது.'),
    GuideText(en: 'The permission page shows only the Google Drive permission for this app\'s files.', ta: 'Permission பக்கத்தில் இந்த app-இன் file-களுக்கான Google Drive அனுமதி மட்டுமே தெரிகிறது.'),
    GuideText(en: 'The Google window closes and all four steps turn green in the app.', ta: 'Google window மூடி, app-இல் நான்கு படிகளும் பச்சையாகின்றன.'),
    GuideText(en: 'The connected email address is correct.', ta: 'இணைக்கப்பட்ட email முகவரி சரியாக உள்ளது.'),
    GuideText(en: 'Organization A can connect its own Google account.', ta: 'Organization A தனது Google account-ஐ இணைக்க முடிகிறது.'),
    GuideText(en: 'Organization B can connect a different Google account.', ta: 'Organization B வேறு Google account-ஐ இணைக்க முடிகிறது.'),
    GuideText(en: 'Neither organization sees the other\'s account.', ta: 'ஒரு organization-இன் account மற்றொன்றுக்குத் தெரியவில்லை.'),
    GuideText(en: 'A test MP4 video uploads, appears in the Drive folder, plays and downloads.', ta: 'Test MP4 வீடியோ upload ஆகி, Drive folder-இல் தெரிந்து, play மற்றும் download ஆகிறது.'),
    GuideText(en: 'Photo upload and download still work (photos do not use Google Drive).', ta: 'Photo upload, download தொடர்ந்து வேலை செய்கின்றன (photo-க்கு Google Drive பயன்படாது).'),
  ],
  links: [
    GuideLink(GuideText.same('Google Cloud Console'), 'https://console.cloud.google.com/'),
    GuideLink(GuideText.same('Google Auth Platform'), 'https://console.cloud.google.com/auth/overview'),
    GuideLink(GuideText.same('Google Drive API'), 'https://console.cloud.google.com/apis/library/drive.googleapis.com'),
    GuideLink(GuideText(en: 'Get started with Google Auth Platform', ta: 'Google Auth Platform தொடக்கம்'), 'https://support.google.com/cloud/answer/15544987'),
    GuideLink(GuideText(en: 'Create access credentials', ta: 'Credentials உருவாக்குதல்'), 'https://developers.google.com/workspace/guides/create-credentials'),
    GuideLink(GuideText(en: 'OAuth 2.0 for web server apps', ta: 'Web server app-களுக்கான OAuth 2.0'), 'https://developers.google.com/identity/protocols/oauth2/web-server'),
    GuideLink(GuideText(en: 'Pop-up sign-in used by this app', ta: 'இந்த app பயன்படுத்தும் pop-up sign-in'), 'https://developers.google.com/identity/oauth2/web/guides/use-code-model'),
    GuideLink(GuideText(en: 'Google Drive API scopes', ta: 'Google Drive API scope-கள்'), 'https://developers.google.com/workspace/drive/api/guides/api-specific-auth'),
    GuideLink(GuideText(en: 'Brand verification', ta: 'Brand verification'), 'https://developers.google.com/identity/protocols/oauth2/production-readiness/brand-verification'),
    GuideLink(GuideText(en: 'Google Drive uploads', ta: 'Google Drive upload'), 'https://developers.google.com/workspace/drive/api/guides/manage-uploads'),
    GuideLink(GuideText(en: 'Apps with access to your Google account', ta: 'உங்கள் Google account-ஐ அணுகும் app-கள்'), 'https://myaccount.google.com/permissions'),
  ],
);
