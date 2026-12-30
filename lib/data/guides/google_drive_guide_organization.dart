import '../models/setup_guide_models.dart';

const String _img = 'assets/images/google_drive_guide/organization_connection';

/// Section A: how an organization connects its own Google Drive.
const GuideSection googleDriveUserSection = GuideSection(
  id: 'organization',
  title: GuideText(en: 'How to Connect Your Google Drive', ta: 'உங்கள் Google Drive-ஐ இணைப்பது எப்படி'),
  audience: GuideText(en: 'For organization admins', ta: 'Organization Admin-களுக்கு'),
  description: GuideText(
    en: 'Connect your organization\'s Google account so participant videos are stored in your own Google Drive.',
    ta: 'உங்கள் organization-இன் Google account-ஐ இணைத்தால், போட்டியாளர்களின் வீடியோக்கள் உங்கள் சொந்த Google Drive-இல் சேமிக்கப்படும்.',
  ),
  steps: [
    GuideStep(
      id: 'org-open-settings',
      title: GuideText(en: 'Open the Google Drive settings', ta: 'Google Drive அமைப்பைத் திறக்கவும்'),
      path: 'COMPETITIONS > your competition > Brochure > Google Drive for video uploads',
      summary: GuideText(
        en: 'Google Drive is connected inside a competition. After the first connection, every other competition can use the same account with one click.',
        ta: 'Google Drive ஒரு competition-க்குள் இணைக்கப்படுகிறது. முதல் முறை இணைத்த பிறகு, மற்ற competition-களுக்கும் அதே account-ஐ ஒரே click-இல் பயன்படுத்தலாம்.',
      ),
      actions: [
        GuideText(
          en: 'Open the app in a web browser (Chrome or Edge) on a computer and log in.',
          ta: 'கணினியில் Chrome அல்லது Edge browser-இல் app-ஐ திறந்து login செய்யவும்.',
        ),
        GuideText(
          en: 'Check that you are logged in with the correct organization\'s account.',
          ta: 'சரியான organization-இன் account-இல் login செய்துள்ளீர்களா என்று சரிபார்க்கவும்.',
        ),
        GuideText(
          en: 'In the left menu, click COMPETITIONS. Create a new competition or edit an existing one.',
          ta: 'இடது menu-வில் COMPETITIONS-ஐ click செய்யவும். புதிய competition உருவாக்கவும் அல்லது ஏற்கனவே உள்ளதை edit செய்யவும்.',
        ),
        GuideText(
          en: 'Find the Brochure card. Below the brochure you will see "Google Drive for video uploads".',
          ta: 'Brochure பகுதியைக் கண்டறியவும். அதன் கீழே "Google Drive for video uploads" இருக்கும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/01_competition_form.jpg',
          GuideText(
            en: 'Competition form: open COMPETITIONS (1), then find "Google Drive for video uploads" (2).',
            ta: 'Competition form: COMPETITIONS-ஐ திறந்து (1), "Google Drive for video uploads" பகுதியைப் பார்க்கவும் (2).',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.info,
          GuideText(
            en: 'This guide is always available under SETTINGS > Google Drive Guide.',
            ta: 'இந்த வழிகாட்டியை SETTINGS > Google Drive Guide-இல் எப்போது வேண்டுமானாலும் பார்க்கலாம்.',
          ),
        ),
        GuideNote(
          GuideNoteKind.warning,
          GuideText(
            en: 'Connecting a Google account works only in the web app, because Google opens its own sign-in window in the browser.',
            ta: 'Google account-ஐ web app-இல் மட்டுமே இணைக்க முடியும். ஏனெனில் Google தனது sign-in window-ஐ browser-இல் திறக்கும்.',
          ),
        ),
      ],
      expected: GuideText(
        en: 'You can see the "Google Drive for video uploads" box and its current status.',
        ta: '"Google Drive for video uploads" பெட்டியும் அதன் தற்போதைய நிலையும் தெரியும்.',
      ),
      mistake: GuideText(
        en: 'The COMPETITIONS menu is missing when your role cannot manage competitions. Ask your Organization Admin for access.',
        ta: 'உங்கள் role-க்கு competition அனுமதி இல்லையெனில் COMPETITIONS menu தெரியாது. உங்கள் Organization Admin-இடம் அனுமதி கேட்கவும்.',
      ),
    ),
    GuideStep(
      id: 'org-start-connection',
      title: GuideText(en: 'Start the Google Drive connection', ta: 'Google Drive இணைப்பைத் தொடங்கவும்'),
      path: 'Google Drive for video uploads > Connect Google Drive',
      summary: GuideText(
        en: 'Check the status and click Connect Google Drive. The very first time, the app also asks for your organization\'s Google sign-in details.',
        ta: 'நிலையைப் பார்த்து Connect Google Drive-ஐ click செய்யவும். முதல் முறை மட்டும், உங்கள் organization-இன் Google sign-in விவரங்களையும் app கேட்கும்.',
      ),
      actions: [
        GuideText(
          en: 'Check the status. "Google Drive is not connected" means you need to connect.',
          ta: 'நிலையைப் பார்க்கவும். "Google Drive is not connected" என்றால் இணைக்க வேண்டும்.',
        ),
        GuideText(en: 'Click Connect Google Drive.', ta: 'Connect Google Drive button-ஐ click செய்யவும்.'),
        GuideText(
          en: 'First time only: if "Set up Google sign-in" opens, paste the Client ID and Client secret of your organization, then click Connect Google Drive.',
          ta: 'முதல் முறை மட்டும்: "Set up Google sign-in" திறந்தால், உங்கள் organization-இன் Client ID மற்றும் Client secret-ஐ paste செய்து, Connect Google Drive-ஐ click செய்யவும்.',
        ),
        GuideText(
          en: 'If your organization already has a connected account, choose it and click Use Existing Google Drive. You can then skip to step 5.',
          ta: 'ஏற்கனவே ஒரு account இணைக்கப்பட்டிருந்தால், அதைத் தேர்வு செய்து Use Existing Google Drive-ஐ click செய்யவும். பிறகு நேராக படி 5-க்குச் செல்லலாம்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/02_connect_button.jpg',
          GuideText(
            en: 'Check the status (1), then click Connect Google Drive (2).',
            ta: 'நிலையைப் பார்த்து (1), Connect Google Drive-ஐ click செய்யவும் (2).',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
        GuideImage(
          '$_img/03_first_time_setup.jpg',
          GuideText(
            en: 'First time only: paste the Client ID (1) and Client secret (2), then click Connect Google Drive (3).',
            ta: 'முதல் முறை மட்டும்: Client ID (1), Client secret (2) paste செய்து, Connect Google Drive (3) click செய்யவும்.',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.info,
          GuideText(
            en: 'The Client ID and Client secret come from the start-to-finish guide. An admin of your organization does this once; it is saved for the whole organization.',
            ta: 'Client ID மற்றும் Client secret, start-to-finish வழிகாட்டியில் உருவாக்கப்படுகின்றன. Organization Admin இதை ஒருமுறை செய்தால் போதும்; முழு organization-க்கும் சேமிக்கப்படும்.',
          ),
        ),
        GuideNote(
          GuideNoteKind.security,
          GuideText(
            en: 'Never send the Client secret by WhatsApp or email. The app stores it encrypted and never shows it again.',
            ta: 'Client secret-ஐ WhatsApp அல்லது email-இல் அனுப்ப வேண்டாம். App அதை encrypt செய்து சேமிக்கும்; மீண்டும் காட்டாது.',
          ),
        ),
      ],
      expected: GuideText(
        en: 'The Connect Google Drive window shows a Continue with Google button.',
        ta: 'Connect Google Drive window-இல் Continue with Google button தெரியும்.',
      ),
      mistake: GuideText(
        en: 'Typing a Gmail address in the Client ID box. The Client ID always ends with .apps.googleusercontent.com.',
        ta: 'Client ID பெட்டியில் Gmail முகவரியை type செய்வது தவறு. Client ID எப்போதும் .apps.googleusercontent.com என்று முடியும்.',
      ),
    ),
    GuideStep(
      id: 'org-select-account',
      title: GuideText(en: 'Select your Google account', ta: 'உங்கள் Google account-ஐ தேர்வு செய்யவும்'),
      path: 'Connect Google Drive > Continue with Google',
      summary: GuideText(
        en: 'Google opens its own secure window. Choose the account that belongs to your organization.',
        ta: 'Google தனது பாதுகாப்பான window-ஐ திறக்கும். உங்கள் organization-க்கு சொந்தமான account-ஐ தேர்வு செய்யவும்.',
      ),
      actions: [
        GuideText(en: 'Click Continue with Google.', ta: 'Continue with Google-ஐ click செய்யவும்.'),
        GuideText(
          en: 'In the Google window, click your organization\'s Google account.',
          ta: 'Google window-இல் உங்கள் organization-இன் Google account-ஐ click செய்யவும்.',
        ),
        GuideText(
          en: 'If the correct account is not listed, click Use another account.',
          ta: 'சரியான account பட்டியலில் இல்லையெனில், Use another account-ஐ click செய்யவும்.',
        ),
        GuideText(
          en: 'Enter the password and complete Google\'s verification if asked.',
          ta: 'Google கேட்டால் password கொடுத்து verification-ஐ முடிக்கவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/04_continue_with_google.jpg',
          GuideText(en: 'Click Continue with Google (1).', ta: 'Continue with Google-ஐ click செய்யவும் (1).'),
          kind: GuideImageKind.appScreenshot,
        ),
        GuideImage(
          '$_img/05_choose_account.jpg',
          GuideText(
            en: 'Choose the organization\'s account (1), or click Use another account (2).',
            ta: 'Organization account-ஐ தேர்வு செய்யவும் (1), அல்லது Use another account-ஐ click செய்யவும் (2).',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.tip,
          GuideText(
            en: 'Use an account the organization owns, not a staff member\'s personal account. Check that it has enough free storage for videos.',
            ta: 'ஊழியரின் தனிப்பட்ட account-ஐ விட organization-க்கு சொந்தமான account-ஐ பயன்படுத்தவும். வீடியோக்களுக்குப் போதுமான storage உள்ளதா என்று பார்க்கவும்.',
          ),
        ),
      ],
      expected: GuideText(
        en: 'Google shows the permission page for the account you chose.',
        ta: 'நீங்கள் தேர்வு செய்த account-க்கான permission பக்கத்தை Google காட்டும்.',
      ),
      mistake: GuideText(
        en: 'No window opens when the browser blocks pop-ups. Allow pop-ups for this site and click Continue with Google again.',
        ta: 'Browser pop-up-ஐ தடுத்தால் window திறக்காது. இந்த site-க்கு pop-up அனுமதி கொடுத்து, மீண்டும் Continue with Google-ஐ click செய்யவும்.',
      ),
    ),
    GuideStep(
      id: 'org-grant-permission',
      title: GuideText(en: 'Grant permission', ta: 'அனுமதி வழங்கவும்'),
      path: 'Google window > Continue / Allow',
      summary: GuideText(
        en: 'The application needs permission to create and manage the files that it stores in your organization\'s Google Drive.',
        ta: 'உங்கள் organization-இன் Google Drive-இல் app சேமிக்கும் file-களை உருவாக்கவும் நிர்வகிக்கவும் இந்த அனுமதி தேவை.',
      ),
      actions: [
        GuideText(
          en: 'Check the app name or website address at the top. It should be the name your admin set, or yogacompetition.in.',
          ta: 'மேலே உள்ள app பெயர் அல்லது website முகவரியைப் பார்க்கவும். உங்கள் admin கொடுத்த பெயர் அல்லது yogacompetition.in இருக்க வேண்டும்.',
        ),
        GuideText(
          en: 'Read the Google Drive permission. It covers only the files this app creates or uses.',
          ta: 'Google Drive permission-ஐ படிக்கவும். இந்த app உருவாக்கும் அல்லது பயன்படுத்தும் file-களுக்கு மட்டுமே இது பொருந்தும்.',
        ),
        GuideText(
          en: 'If a tick box is shown next to the permission, tick it.',
          ta: 'Permission அருகில் tick box இருந்தால், அதை tick செய்யவும்.',
        ),
        GuideText(
          en: 'Click Continue or Allow (Google may show either word).',
          ta: 'Continue அல்லது Allow-ஐ click செய்யவும் (Google இரண்டில் ஒன்றைக் காட்டும்).',
        ),
      ],
      images: [
        GuideImage(
          '$_img/06_grant_permission.jpg',
          GuideText(
            en: 'Check the app (1) and the permission (2), then click Continue or Allow (3).',
            ta: 'App (1), permission (2) சரிபார்த்து, Continue அல்லது Allow (3) click செய்யவும்.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.security,
          GuideText(
            en: 'The app cannot see your other Drive files, photos or documents. It only gets access to folders and videos it creates itself.',
            ta: 'உங்கள் Drive-இல் உள்ள மற்ற file, photo, document எதையும் app பார்க்க முடியாது. அது உருவாக்கிய folder மற்றும் வீடியோக்களை மட்டுமே அணுக முடியும்.',
          ),
        ),
      ],
      expected: GuideText(
        en: 'The Google window closes by itself and the app shows its progress.',
        ta: 'Google window தானாக மூடும்; app தனது progress-ஐ காட்டும்.',
      ),
      mistake: GuideText(
        en: 'Clicking Cancel. The app then says that Google access was not allowed. Click Continue with Google and try again.',
        ta: 'Cancel-ஐ click செய்வது. அப்போது "Google access was not allowed" என்று app சொல்லும். மீண்டும் Continue with Google-ஐ click செய்யவும்.',
      ),
    ),
    GuideStep(
      id: 'org-verify-connection',
      title: GuideText(en: 'Verify the connection', ta: 'இணைப்பைச் சரிபார்க்கவும்'),
      path: 'Google Drive for video uploads > Connected',
      summary: GuideText(
        en: 'The app checks the account, creates the folder and shows the result.',
        ta: 'App account-ஐ சரிபார்த்து, folder-ஐ உருவாக்கி, முடிவைக் காட்டும்.',
      ),
      actions: [
        GuideText(
          en: 'Wait until all four steps have a green tick. Do not close the window.',
          ta: 'நான்கு படிகளுக்கும் பச்சை tick வரும் வரை காத்திருக்கவும். Window-ஐ மூட வேண்டாம்.',
        ),
        GuideText(en: 'Click Done.', ta: 'Done-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Check that the status says Connected and the email address is your organization\'s account.',
          ta: 'நிலை Connected என்றும், email முகவரி உங்கள் organization account என்றும் உள்ளதா என்று பார்க்கவும்.',
        ),
        GuideText(
          en: 'Click Open Google Drive to see the competition folder.',
          ta: 'Competition folder-ஐ பார்க்க Open Google Drive-ஐ click செய்யவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/07_connection_progress.jpg',
          GuideText(
            en: 'All steps are complete (1). Click Done (2).',
            ta: 'எல்லா படிகளும் முடிந்தன (1). Done-ஐ click செய்யவும் (2).',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
        GuideImage(
          '$_img/08_connected.jpg',
          GuideText(
            en: 'The status is Connected (1) with the correct account (2) and folder (3).',
            ta: 'நிலை Connected (1), சரியான account (2), folder (3).',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.warning,
          GuideText(
            en: 'For a new competition the status says Ready. Save the competition: the folder is created and the connection is completed at that moment.',
            ta: 'புதிய competition என்றால் நிலை Ready என்று காட்டும். Competition-ஐ save செய்யவும்; அப்போதுதான் folder உருவாகி இணைப்பு முழுமையாகும்.',
          ),
        ),
      ],
      expected: GuideText(
        en: 'A green Connected label, the correct email address and the folder name.',
        ta: 'பச்சை நிற Connected label, சரியான email முகவரி, folder பெயர் ஆகியவை தெரியும்.',
      ),
      mistake: GuideText(
        en: 'Leaving a new competition without saving it. Google Drive is then not connected to that competition.',
        ta: 'புதிய competition-ஐ save செய்யாமல் வெளியேறுவது. அப்போது அந்த competition-க்கு Google Drive இணைக்கப்படாது.',
      ),
    ),
    GuideStep(
      id: 'org-completed',
      title: GuideText(en: 'Connection completed', ta: 'இணைப்பு முடிந்தது'),
      summary: GuideText(
        en: 'Your organization\'s own Google Drive is now used for this competition\'s video uploads.',
        ta: 'இந்த competition-இன் வீடியோ upload-களுக்கு இனி உங்கள் organization-இன் சொந்த Google Drive பயன்படுத்தப்படும்.',
      ),
      actions: [
        GuideText(
          en: 'Participants upload MP4 videos (up to 500 MB each). They are saved in the "Yoga competition videos" folder of your Drive, with one folder per competition.',
          ta: 'போட்டியாளர்கள் MP4 வீடியோக்களை (ஒவ்வொன்றும் 500 MB வரை) upload செய்யலாம். அவை உங்கள் Drive-இல் "Yoga competition videos" folder-இல், ஒவ்வொரு competition-க்கும் தனி folder-ஆக சேமிக்கப்படும்.',
        ),
        GuideText(
          en: 'Participants and jury members do not connect a Google account. One connection by an admin is enough.',
          ta: 'போட்டியாளர்களும் jury-யும் Google account இணைக்கத் தேவையில்லை. Admin ஒருமுறை இணைத்தால் போதும்.',
        ),
        GuideText(
          en: 'For your next competition, choose the same account and click Use Existing Google Drive.',
          ta: 'அடுத்த competition-க்கு அதே account-ஐ தேர்வு செய்து, Use Existing Google Drive-ஐ click செய்யவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/09_connection_overview.jpg',
          GuideText(
            en: 'Each organization has its own connection and its own Drive.',
            ta: 'ஒவ்வொரு organization-க்கும் தனி இணைப்பு, தனி Drive.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.info,
          GuideText(
            en: 'Only participant MP4 videos go to Google Drive. Photos, brochures and certificates stay on the application server, so they work without Google Drive.',
            ta: 'போட்டியாளர்களின் MP4 வீடியோக்கள் மட்டுமே Google Drive-க்குச் செல்லும். Photo, brochure, certificate ஆகியவை application server-இல் இருக்கும்; அவற்றுக்கு Google Drive தேவையில்லை.',
          ),
        ),
        GuideNote(
          GuideNoteKind.warning,
          GuideText(
            en: 'Do not delete the "Yoga competition videos" folder or its videos in Google Drive. The app cannot play videos that were deleted there.',
            ta: 'Google Drive-இல் "Yoga competition videos" folder-ஐ அல்லது அதன் வீடியோக்களை delete செய்ய வேண்டாம். அங்கே delete செய்த வீடியோக்களை app play செய்ய முடியாது.',
          ),
        ),
      ],
      expected: GuideText(
        en: 'A test video uploaded by a participant appears in the competition\'s folder and plays in the app.',
        ta: 'போட்டியாளர் upload செய்த test வீடியோ competition folder-இல் தெரியும்; app-இலும் play ஆகும்.',
      ),
    ),
    GuideStep(
      id: 'org-questions',
      title: GuideText(en: 'Common questions', ta: 'பொதுவான கேள்விகள்'),
      path: 'Google Drive for video uploads > Manage',
      summary: GuideText(
        en: 'Use Manage to change the account, reconnect or disconnect. Open a question to read the answer.',
        ta: 'Account-ஐ மாற்ற, reconnect அல்லது disconnect செய்ய Manage-ஐ பயன்படுத்தவும். பதிலைப் படிக்க கேள்வியைத் திறக்கவும்.',
      ),
      actions: [
        GuideText(
          en: 'Click Manage to see all Google accounts your organization has connected.',
          ta: 'உங்கள் organization இணைத்த எல்லா Google account-களையும் பார்க்க Manage-ஐ click செய்யவும்.',
        ),
        GuideText(
          en: 'Click Reconnect when the status says "Reconnect needed".',
          ta: 'நிலை "Reconnect needed" என்று காட்டினால் Reconnect-ஐ click செய்யவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/10_manage_accounts.jpg',
          GuideText(
            en: 'Manage: choose an account (1), connect another one (2), then confirm (3).',
            ta: 'Manage: account-ஐ தேர்வு செய்யவும் (1), வேறு account இணைக்கவும் (2), பிறகு உறுதி செய்யவும் (3).',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
        GuideImage(
          '$_img/11_reconnect_needed.jpg',
          GuideText(
            en: '"Reconnect needed" (1): click Reconnect (2) and sign in with the same account.',
            ta: '"Reconnect needed" (1): Reconnect-ஐ click செய்து (2), அதே account-இல் sign in செய்யவும்.',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
      ],
      topics: googleDriveUserQuestions,
      expected: GuideText(
        en: 'You know how to change, reconnect and disconnect your organization\'s Google Drive.',
        ta: 'Google Drive-ஐ மாற்றுவது, reconnect செய்வது, disconnect செய்வது எப்படி என்று உங்களுக்குத் தெரியும்.',
      ),
    ),
  ],
);

/// Checked against GoogleDriveConnectionService, CompetitionDriveAssignmentService and GoogleDriveErrors.
const List<GuideTopic> googleDriveUserQuestions = [
  GuideTopic(
    GuideText(en: 'What if the wrong Google account is connected?', ta: 'தவறான Google account இணைக்கப்பட்டால் என்ன செய்வது?'),
    GuideText(
      en: 'Click Manage, then Connect Another Google Drive, and sign in with the correct account. New videos go to the new account. Then disconnect the wrong account from its menu in the same window.',
      ta: 'Manage-ஐ click செய்து, Connect Another Google Drive மூலம் சரியான account-இல் sign in செய்யவும். புதிய வீடியோக்கள் புதிய account-க்குச் செல்லும். பிறகு அதே window-இல் தவறான account-ஐ disconnect செய்யவும்.',
    ),
  ),
  GuideTopic(
    GuideText(en: 'Can an organization change its Google account?', ta: 'Organization தனது Google account-ஐ மாற்ற முடியுமா?'),
    GuideText(
      en: 'Yes, for each competition. Videos uploaded earlier are not moved: they stay in the old Drive and still play as long as the old account stays connected.',
      ta: 'முடியும்; ஒவ்வொரு competition-க்கும் தனியாக மாற்றலாம். முன்பு upload செய்த வீடியோக்கள் நகர்த்தப்படாது. அவை பழைய Drive-இலேயே இருக்கும்; பழைய account இணைப்பில் இருக்கும் வரை play ஆகும்.',
    ),
  ),
  GuideTopic(
    GuideText(en: 'What happens when Google Drive is disconnected?', ta: 'Google Drive-ஐ disconnect செய்தால் என்ன ஆகும்?'),
    GuideText(
      en: 'Disconnect in a competition only stops new uploads for that competition; uploaded videos can still be played. "Disconnect account" under Manage removes the whole account: the app then cannot play or download videos stored there until the same account is connected again. The app refuses this while a competition still uses the account.',
      ta: 'ஒரு competition-இல் Disconnect செய்தால் அந்த competition-க்கு புதிய upload மட்டும் நிற்கும்; ஏற்கனவே உள்ள வீடியோக்கள் play ஆகும். Manage-இல் உள்ள "Disconnect account" முழு account-ஐயும் நீக்கும்: அதே account-ஐ மீண்டும் இணைக்கும் வரை அங்குள்ள வீடியோக்களை app play அல்லது download செய்ய முடியாது. ஒரு competition அந்த account-ஐ பயன்படுத்தும் வரை app இதை அனுமதிக்காது.',
    ),
  ),
  GuideTopic(
    GuideText(en: 'Does disconnecting delete existing files?', ta: 'Disconnect செய்தால் பழைய file-கள் delete ஆகுமா?'),
    GuideText(
      en: 'No. Disconnecting never deletes files; they stay in your Google Drive. The app moves a video to the Drive trash only when that video is replaced or removed in the app.',
      ta: 'இல்லை. Disconnect செய்வதால் எந்த file-உம் delete ஆகாது; அவை உங்கள் Google Drive-இலேயே இருக்கும். App-இல் ஒரு வீடியோவை மாற்றினால் அல்லது நீக்கினால் மட்டுமே, அந்த வீடியோ Drive trash-க்குச் செல்லும்.',
    ),
  ),
  GuideTopic(
    GuideText(en: 'What happens when Google Drive storage is full?', ta: 'Google Drive storage நிரம்பினால் என்ன ஆகும்?'),
    GuideText(
      en: 'New video uploads fail until there is space. Existing videos are not affected. Free up space or buy more Google storage; no reconnection is needed.',
      ta: 'இடம் கிடைக்கும் வரை புதிய வீடியோ upload தோல்வியடையும். ஏற்கனவே உள்ள வீடியோக்களுக்குப் பாதிப்பில்லை. Drive-இல் இடத்தை காலி செய்யவும் அல்லது கூடுதல் storage வாங்கவும்; மீண்டும் இணைக்கத் தேவையில்லை.',
    ),
  ),
  GuideTopic(
    GuideText(en: 'What happens when the authorization expires?', ta: 'Authorization காலாவதியானால் என்ன ஆகும்?'),
    GuideText(
      en: 'The status changes to "Reconnect needed" and uploads stop. Click Reconnect and sign in with the same account. The same folder is used again and nothing is lost. If this happens every seven days, the Google Cloud app is still in Testing: see step 7 of the start-to-finish guide.',
      ta: 'நிலை "Reconnect needed" என்று மாறும்; upload நிற்கும். Reconnect-ஐ click செய்து அதே account-இல் sign in செய்யவும். அதே folder மீண்டும் பயன்படுத்தப்படும்; எதுவும் இழக்கப்படாது. ஒவ்வொரு ஏழு நாட்களுக்கும் இப்படி நடந்தால், Google Cloud app இன்னும் Testing நிலையில் உள்ளது: start-to-finish வழிகாட்டியின் படி 7-ஐ பார்க்கவும்.',
    ),
  ),
  GuideTopic(
    GuideText(en: 'Can two organizations use different Google accounts?', ta: 'இரண்டு organization-கள் வேறு வேறு Google account பயன்படுத்த முடியுமா?'),
    GuideText(
      en: 'Yes. Every organization has separate connections. One organization cannot see or use another organization\'s Google account in the app.',
      ta: 'முடியும். ஒவ்வொரு organization-க்கும் தனித்தனி இணைப்பு உள்ளது. ஒரு organization மற்றொரு organization-இன் Google account-ஐ app-இல் பார்க்கவோ பயன்படுத்தவோ முடியாது.',
    ),
  ),
];
