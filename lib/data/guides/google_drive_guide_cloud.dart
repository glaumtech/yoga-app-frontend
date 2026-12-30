import '../models/setup_guide_models.dart';

const String _img = 'assets/images/google_drive_guide';

/// First-time setup from nothing to a working connection, for admins.
/// Google Cloud labels checked against Google's help pages
/// in December 2026 (links in each step).
const GuideSection googleDriveAdminSection = GuideSection(
  id: 'google-cloud',
  adminOnly: true,
  title: GuideText(
    en: 'Create and Connect Google Drive – Start to Finish',
    ta: 'Google Drive உருவாக்கி இணைப்பது – தொடக்கம் முதல் முடிவு வரை',
  ),
  audience: GuideText(en: 'For administrators doing the first setup', ta: 'முதல் முறை அமைக்கும் Admin-களுக்கு'),
  description: GuideText(
    en: 'The first-time setup in order: Google account, Google Cloud project, Drive API, OAuth client, connection and test. Done once per organization.',
    ta: 'முதல் முறை அமைப்பு, வரிசையாக: Google account, Google Cloud project, Drive API, OAuth client, இணைப்பு, சோதனை. ஒரு organization-க்கு ஒருமுறை செய்தால் போதும்.',
  ),
  steps: [
    GuideStep(
      id: 'cloud-account',
      title: GuideText(en: 'Create the organization\'s Google account', ta: 'Organization-க்கான Google account-ஐ உருவாக்கவும்'),
      path: 'accounts.google.com > Create account',
      summary: GuideText(
        en: 'Google Drive comes with a Google account. The videos will be stored in this account\'s Drive. If your organization already has an account, use it and go to step 2.',
        ta: 'Google account உருவாக்கினால் Google Drive-உம் கிடைக்கும். வீடியோக்கள் இந்த account-இன் Drive-இல் சேமிக்கப்படும். ஏற்கனவே account இருந்தால், அதையே பயன்படுத்தி படி 2-க்குச் செல்லவும்.',
      ),
      actions: [
        GuideText(en: 'Open accounts.google.com and click Create account.', ta: 'accounts.google.com-ஐ திறந்து Create account-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Choose the account type and enter the details Google asks for. Click Next after each page.',
          ta: 'Account வகையைத் தேர்வு செய்து, Google கேட்கும் விவரங்களைக் கொடுக்கவும். ஒவ்வொரு பக்கத்திலும் Next-ஐ click செய்யவும்.',
        ),
        GuideText(
          en: 'Choose a username that belongs to the organization, not to one person, and a strong password.',
          ta: 'ஒரு நபருக்கு அல்லாமல் organization-க்கு உரிய username-ஐயும், வலுவான password-ஐயும் தேர்வு செய்யவும்.',
        ),
        GuideText(
          en: 'Add a recovery phone or email so the organization does not lose the account.',
          ta: 'Account தொலையாமல் இருக்க, recovery phone அல்லது email சேர்க்கவும்.',
        ),
        GuideText(en: 'Open drive.google.com with the new account to check that Drive opens.', ta: 'புதிய account-இல் drive.google.com-ஐ திறந்து, Drive திறக்கிறதா என்று பார்க்கவும்.'),
      ],
      images: [
        GuideImage(
          '$_img/google_cloud_project/00_roadmap.jpg',
          GuideText(en: 'The whole setup from start to finish.', ta: 'தொடக்கம் முதல் முடிவு வரை முழு அமைப்பு.'),
        ),
        GuideImage(
          '$_img/google_cloud_project/03_create_account.jpg',
          GuideText(
            en: 'Click Create account (1), choose a username (2) and a strong password (3), then Next (4).',
            ta: 'Create account-ஐ click செய்து (1), username (2), வலுவான password (3) கொடுத்து, Next-ஐ click செய்யவும் (4).',
          ),
        ),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'How much storage is free?', ta: 'எவ்வளவு storage இலவசம்?'),
          GuideText(
            en: 'Each Google account includes up to 15 GB, shared by Gmail, Google Drive and Google Photos. A video can be up to 500 MB, so 15 GB holds about 30 videos of the largest size. For more, the account owner can buy storage from Google.',
            ta: 'ஒவ்வொரு Google account-க்கும் 15 GB வரை இலவசம்; Gmail, Google Drive, Google Photos மூன்றும் இதைப் பகிர்ந்துகொள்ளும். ஒரு வீடியோ 500 MB வரை இருக்கலாம்; அதனால் பெரிய அளவு வீடியோக்கள் சுமார் 30 சேமிக்கலாம். கூடுதல் storage-ஐ account உரிமையாளர் Google-இடம் வாங்கலாம்.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Do I need to create a folder in Drive?', ta: 'Drive-இல் folder உருவாக்க வேண்டுமா?'),
          GuideText(
            en: 'No. The app creates the "Yoga competition videos" folder and one folder for each competition.',
            ta: 'வேண்டாம். "Yoga competition videos" folder-ஐயும் ஒவ்வொரு competition-க்கும் ஒரு folder-ஐயும் app தானாக உருவாக்கும்.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.security,
          GuideText(
            en: 'The app never asks for this password. Type it only on Google\'s own pages.',
            ta: 'இந்த password-ஐ app ஒருபோதும் கேட்காது. Google-இன் பக்கங்களில் மட்டுமே கொடுக்கவும்.',
          ),
        ),
      ],
      expected: GuideText(en: 'You can sign in to Google and open the account\'s Drive.', ta: 'Google-இல் sign in செய்து, அந்த account-இன் Drive-ஐ திறக்க முடியும்.'),
      mistake: GuideText(
        en: 'Using a staff member\'s personal account. When that person leaves, the organization can lose its videos.',
        ta: 'ஊழியரின் தனிப்பட்ட account-ஐ பயன்படுத்துவது. அவர் விலகினால், organization தனது வீடியோக்களை இழக்கலாம்.',
      ),
      links: [
        GuideLink(GuideText(en: 'Google help: create an account', ta: 'Google உதவி: account உருவாக்குதல்'), 'https://support.google.com/accounts/answer/27441'),
        GuideLink(GuideText(en: 'Google help: storage', ta: 'Google உதவி: storage'), 'https://support.google.com/drive/answer/9312312'),
        GuideLink(GuideText.same('Google Drive'), 'https://drive.google.com/'),
      ],
    ),
    GuideStep(
      id: 'cloud-project',
      title: GuideText(en: 'Open Google Cloud Console', ta: 'Google Cloud Console-ஐ திறக்கவும்'),
      path: 'Google Cloud Console > project selector',
      summary: GuideText(
        en: 'A Google Cloud project holds the Drive API and the Google sign-in that the app uses.',
        ta: 'App பயன்படுத்தும் Drive API மற்றும் Google sign-in ஆகியவை ஒரு Google Cloud project-க்குள் இருக்கும்.',
      ),
      actions: [
        GuideText(en: 'Open console.cloud.google.com.', ta: 'console.cloud.google.com-ஐ திறக்கவும்.'),
        GuideText(
          en: 'Sign in with the Google account that will own this setup. It can differ from the account that stores the videos.',
          ta: 'இந்த அமைப்புக்கு உரிமையாளராக இருக்கும் Google account-இல் sign in செய்யவும். வீடியோக்களை சேமிக்கும் account வேறாக இருக்கலாம்.',
        ),
        GuideText(en: 'Click the project selector at the top of the page.', ta: 'பக்கத்தின் மேலே உள்ள project selector-ஐ click செய்யவும்.'),
        GuideText(
          en: 'If your organization already has a project for this app, select it and go to step 4. Otherwise continue with step 3.',
          ta: 'இந்த app-க்கு ஏற்கனவே ஒரு project இருந்தால், அதைத் தேர்வு செய்து படி 4-க்குச் செல்லவும். இல்லையெனில் படி 3-க்குச் செல்லவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/google_cloud_project/01_project_selector.jpg',
          GuideText(
            en: 'Click the project selector (1), then choose your project (2) or create one (3).',
            ta: 'Project selector-ஐ click செய்து (1), உங்கள் project-ஐ தேர்வு செய்யவும் (2) அல்லது புதிதாக உருவாக்கவும் (3).',
          ),
        ),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'How often is this done?', ta: 'இதை எத்தனை முறை செய்ய வேண்டும்?'),
          GuideText(
            en: 'Once per organization. The app saves one Google sign-in (Client ID and secret) for each organization and reuses it for every competition and every Google account of that organization.',
            ta: 'ஒரு organization-க்கு ஒருமுறை. App ஒவ்வொரு organization-க்கும் ஒரு Google sign-in-ஐ (Client ID, secret) சேமித்து, அந்த organization-இன் எல்லா competition மற்றும் Google account-களுக்கும் பயன்படுத்தும்.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Can one project serve several organizations?', ta: 'ஒரே project-ஐ பல organization-கள் பயன்படுத்த முடியுமா?'),
          GuideText(
            en: 'Yes. An application owner can keep one Google Cloud project and have the same Client ID and secret saved in each organization. Each organization still connects its own Google account and the connections stay separate. The owner is then responsible for sharing the secret safely.',
            ta: 'முடியும். Application owner ஒரே Google Cloud project-ஐ வைத்து, அதே Client ID மற்றும் secret-ஐ ஒவ்வொரு organization-இலும் சேமிக்கலாம். ஒவ்வொரு organization-உம் தனது Google account-ஐயே இணைக்கும்; இணைப்புகள் தனித்தனியாக இருக்கும். Secret-ஐ பாதுகாப்பாகப் பகிர்வது owner-இன் பொறுப்பு.',
          ),
        ),
      ],
      expected: GuideText(en: 'Google Cloud Console is open with your account.', ta: 'உங்கள் account-இல் Google Cloud Console திறந்திருக்கும்.'),
      links: [GuideLink(GuideText.same('Google Cloud Console'), 'https://console.cloud.google.com/')],
    ),
    GuideStep(
      id: 'cloud-create-project',
      title: GuideText(en: 'Create a Google Cloud project', ta: 'Google Cloud project-ஐ உருவாக்கவும்'),
      path: 'Project selector > New project',
      summary: GuideText(
        en: 'Create one project for this app. Every following step is done inside it.',
        ta: 'இந்த app-க்கு ஒரு project உருவாக்கவும். அடுத்த எல்லாப் படிகளும் இதற்குள் செய்யப்படும்.',
      ),
      actions: [
        GuideText(en: 'In the project selector, click New project.', ta: 'Project selector-இல் New project-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Project name: enter a clear name such as "Yoga App Project" (4 to 30 characters).',
          ta: 'Project name: "Yoga App Project" போன்ற தெளிவான பெயரைக் கொடுக்கவும் (4 முதல் 30 எழுத்துகள்).',
        ),
        GuideText(
          en: 'Location or Parent resource: keep "No organization" if you use a normal Google account.',
          ta: 'Location அல்லது Parent resource: சாதாரண Google account என்றால் "No organization" என்றே விடவும்.',
        ),
        GuideText(en: 'Click Create and wait until Google finishes.', ta: 'Create-ஐ click செய்து, முடியும் வரை காத்திருக்கவும்.'),
        GuideText(
          en: 'Open the project selector again and select the new project. Check its name at the top before every following step.',
          ta: 'மீண்டும் project selector-ஐ திறந்து புதிய project-ஐ தேர்வு செய்யவும். அடுத்த ஒவ்வொரு படிக்கும் முன், மேலே உள்ள பெயரைச் சரிபார்க்கவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/google_cloud_project/02_new_project.jpg',
          GuideText(
            en: 'Enter the project name (1), check the location (2) and click Create (3). Then select the project (4).',
            ta: 'Project பெயர் கொடுத்து (1), location-ஐ பார்த்து (2), Create-ஐ click செய்யவும் (3). பிறகு project-ஐ தேர்வு செய்யவும் (4).',
          ),
        ),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'Does it cost anything?', ta: 'கட்டணம் உண்டா?'),
          GuideText(
            en: 'Google does not require a billing account to create a project. Its documentation says normal use of the Drive API (Standard tier) is free of charge. Extra Drive storage is separate.',
            ta: 'Project உருவாக்க billing account கட்டாயமில்லை. Drive API-இன் சாதாரண பயன்பாட்டுக்கு (Standard tier) கட்டணம் இல்லை என்று Google கூறுகிறது. கூடுதல் Drive storage தனி.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Can I change the name later?', ta: 'பெயரை பிறகு மாற்ற முடியுமா?'),
          GuideText(
            en: 'The project name can be changed at any time. The Project ID is permanent after creation.',
            ta: 'Project பெயரை எப்போது வேண்டுமானாலும் மாற்றலாம். Project ID-ஐ உருவாக்கிய பிறகு மாற்ற முடியாது.',
          ),
        ),
      ],
      expected: GuideText(en: 'The new project name is shown at the top of the console.', ta: 'Console-இன் மேலே புதிய project பெயர் தெரியும்.'),
      mistake: GuideText(
        en: 'Enabling the API in one project and creating the OAuth client in another. Both must be in the same project.',
        ta: 'ஒரு project-இல் API-ஐ enable செய்து, வேறு project-இல் OAuth client உருவாக்குவது. இரண்டும் ஒரே project-இல் இருக்க வேண்டும்.',
      ),
      links: [
        GuideLink(GuideText(en: 'Google help: create a project', ta: 'Google உதவி: project உருவாக்குதல்'), 'https://developers.google.com/workspace/guides/create-project'),
      ],
    ),
    GuideStep(
      id: 'cloud-drive-api',
      title: GuideText(en: 'Enable Google Drive API', ta: 'Google Drive API-ஐ enable செய்யவும்'),
      path: 'APIs & Services > Library > Google Drive API',
      summary: GuideText(
        en: 'The app can store videos in Google Drive only when this API is on in your project.',
        ta: 'உங்கள் project-இல் இந்த API on-ஆக இருந்தால் மட்டுமே app Google Drive-இல் வீடியோக்களைச் சேமிக்க முடியும்.',
      ),
      actions: [
        GuideText(en: 'Open the menu and click APIs & Services, then Library.', ta: 'Menu-வைத் திறந்து APIs & Services, பிறகு Library-ஐ click செய்யவும்.'),
        GuideText(en: 'Search for Google Drive API and open it.', ta: 'Google Drive API என்று தேடி, அதைத் திறக்கவும்.'),
        GuideText(en: 'Click Enable.', ta: 'Enable-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Check that the page now shows that the API is enabled.',
          ta: 'API enable ஆகிவிட்டது என்று பக்கம் காட்டுகிறதா என்று பார்க்கவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/drive_api/01_api_library.jpg',
          GuideText(
            en: 'In Library (1), search for Google Drive API (2) and open the result (3).',
            ta: 'Library-இல் (1), Google Drive API என்று தேடி (2), முடிவைத் திறக்கவும் (3).',
          ),
        ),
        GuideImage(
          '$_img/drive_api/02_enable_api.jpg',
          GuideText(
            en: 'Click Enable (1). Afterwards the page shows the enabled status (2).',
            ta: 'Enable-ஐ click செய்யவும் (1). பிறகு enabled நிலை தெரியும் (2).',
          ),
        ),
      ],
      expected: GuideText(en: 'Google Drive API is enabled in your project.', ta: 'உங்கள் project-இல் Google Drive API enable ஆகியிருக்கும்.'),
      mistake: GuideText(
        en: 'Opening "Drive Activity API" or "Drive Labels API" by mistake. The correct name is Google Drive API.',
        ta: 'தவறுதலாக "Drive Activity API" அல்லது "Drive Labels API"-ஐ திறப்பது. சரியான பெயர் Google Drive API.',
      ),
      links: [
        GuideLink(GuideText.same('Google Drive API'), 'https://console.cloud.google.com/apis/library/drive.googleapis.com'),
        GuideLink(GuideText(en: 'Google help: enable APIs', ta: 'Google உதவி: API enable செய்தல்'), 'https://developers.google.com/workspace/guides/enable-apis'),
      ],
    ),
    GuideStep(
      id: 'cloud-auth-platform',
      title: GuideText(en: 'Set up Google Auth Platform', ta: 'Google Auth Platform-ஐ அமைக்கவும்'),
      path: 'Google Auth Platform > Overview',
      summary: GuideText(
        en: 'Google Auth Platform controls the sign-in window: the app\'s name (Branding), who may sign in (Audience) and what is requested (Data Access).',
        ta: 'Sign-in window-ஐ Google Auth Platform கட்டுப்படுத்துகிறது: app பெயர் (Branding), யார் sign in செய்யலாம் (Audience), என்ன அனுமதி கேட்கப்படுகிறது (Data Access).',
      ),
      actions: [
        GuideText(
          en: 'Open Google Auth Platform. If it says "Google Auth platform not configured yet", click Get started.',
          ta: 'Google Auth Platform-ஐ திறக்கவும். "Google Auth platform not configured yet" என்று காட்டினால், Get started-ஐ click செய்யவும்.',
        ),
        GuideText(en: 'App Information: enter the app name and User support email, then click Next.', ta: 'App Information: app பெயர், User support email கொடுத்து Next-ஐ click செய்யவும்.'),
        GuideText(en: 'Audience: choose External, then click Next.', ta: 'Audience: External-ஐ தேர்வு செய்து Next-ஐ click செய்யவும்.'),
        GuideText(en: 'Contact Information: enter your email address, then click Next.', ta: 'Contact Information: உங்கள் email முகவரியைக் கொடுத்து Next-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Finish: read and accept the Google API Services User Data Policy, click Continue, then Create.',
          ta: 'Finish: Google API Services User Data Policy-ஐ படித்து ஏற்று, Continue, பிறகு Create-ஐ click செய்யவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/branding/01_get_started.jpg',
          GuideText(
            en: 'Click Get started (1). The menu on the left (2) opens each settings page.',
            ta: 'Get started-ஐ click செய்யவும் (1). இடது menu (2) ஒவ்வொரு settings பக்கத்தையும் திறக்கும்.',
          ),
        ),
        GuideImage(
          '$_img/branding/02_setup_wizard.jpg',
          GuideText(
            en: 'The four parts: App Information (1), Audience (2), Contact Information (3), Finish (4).',
            ta: 'நான்கு பகுதிகள்: App Information (1), Audience (2), Contact Information (3), Finish (4).',
          ),
        ),
      ],
      expected: GuideText(
        en: 'The menu shows Overview, Branding, Audience, Clients, Data Access and Verification Center.',
        ta: 'Menu-வில் Overview, Branding, Audience, Clients, Data Access, Verification Center தெரியும்.',
      ),
      links: [
        GuideLink(GuideText.same('Google Auth Platform'), 'https://console.cloud.google.com/auth/overview'),
        GuideLink(GuideText(en: 'Google help: get started', ta: 'Google உதவி: தொடக்கம்'), 'https://support.google.com/cloud/answer/15544987'),
      ],
    ),
    GuideStep(
      id: 'cloud-branding',
      title: GuideText(en: 'Configure Branding', ta: 'Branding-ஐ அமைக்கவும்'),
      path: 'Google Auth Platform > Branding',
      summary: GuideText(
        en: 'Branding is what people see in the Google permission window.',
        ta: 'Google permission window-இல் பயனர்கள் பார்ப்பது இந்த Branding விவரங்களே.',
      ),
      actions: [
        GuideText(en: 'Check the App name and User support email.', ta: 'App name, User support email சரியாக உள்ளதா என்று பார்க்கவும்.'),
        GuideText(
          en: 'Under App Domain, enter the home page, privacy policy and terms of service links below.',
          ta: 'App Domain-இல் கீழே உள்ள home page, privacy policy, terms of service link-களைக் கொடுக்கவும்.',
        ),
        GuideText(en: 'Under Authorized domains, add yogacompetition.in.', ta: 'Authorized domains-இல் yogacompetition.in-ஐ சேர்க்கவும்.'),
        GuideText(en: 'Check the Developer contact information and click Save.', ta: 'Developer contact information-ஐ சரிபார்த்து Save-ஐ click செய்யவும்.'),
      ],
      images: [
        GuideImage(
          '$_img/branding/03_branding_fields.jpg',
          GuideText(
            en: 'App name and support email (1), domain links (2), authorized domain (3), developer contact (4).',
            ta: 'App பெயர், support email (1), domain link-கள் (2), authorized domain (3), developer contact (4).',
          ),
        ),
      ],
      copyValues: [
        GuideCopyValue(GuideText(en: 'Application home page', ta: 'Application home page'), 'https://yogacompetition.in'),
        GuideCopyValue(GuideText(en: 'Privacy policy link', ta: 'Privacy policy link'), 'https://yogacompetition.in/#/legal/privacy'),
        GuideCopyValue(GuideText(en: 'Terms of service link', ta: 'Terms of service link'), 'https://yogacompetition.in/#/legal/terms'),
        GuideCopyValue(GuideText(en: 'Authorized domain', ta: 'Authorized domain'), 'yogacompetition.in'),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'Which fields are required?', ta: 'எந்த விவரங்கள் கட்டாயம்?'),
          GuideText(
            en: 'App name, User support email and Developer contact information are needed to set up the app. Google asks for the App Domain links for external apps in production and for verification. The logo is optional.',
            ta: 'App-ஐ அமைக்க App name, User support email, Developer contact information தேவை. External app-ஐ production-இல் வைக்கவும் verification-க்கும் App Domain link-களை Google கேட்கிறது. Logo கட்டாயமில்லை.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Should I upload a logo?', ta: 'Logo upload செய்ய வேண்டுமா?'),
          GuideText(
            en: 'Leave it empty at first. For a published external app, a logo is shown only after Google\'s brand verification, and that needs proof that you own the domain.',
            ta: 'முதலில் காலியாக விடவும். Publish செய்த external app-க்கு, Google-இன் brand verification முடிந்த பிறகே logo காட்டப்படும்; அதற்கு domain உங்களுடையது என்று நிரூபிக்க வேண்டும்.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Why does Google show the website address instead of my app name?', ta: 'App பெயருக்குப் பதில் website முகவரியை Google ஏன் காட்டுகிறது?'),
          GuideText(
            en: 'Until the brand is verified, Google may show only the domain. The connection still works.',
            ta: 'Brand verify ஆகும் வரை Google domain-ஐ மட்டும் காட்டலாம். இணைப்பு வழக்கம்போல் வேலை செய்யும்.',
          ),
        ),
      ],
      expected: GuideText(en: 'The Branding page is saved without errors.', ta: 'Branding பக்கம் பிழையின்றி save ஆகும்.'),
      mistake: GuideText(
        en: 'Using "Google" in the app name. Google does not allow names that look like its own products.',
        ta: 'App பெயரில் "Google" என்று பயன்படுத்துவது. தனது தயாரிப்பு போன்ற பெயர்களை Google அனுமதிக்காது.',
      ),
      links: [
        GuideLink(GuideText.same('Branding'), 'https://console.cloud.google.com/auth/branding'),
        GuideLink(GuideText(en: 'Google help: branding', ta: 'Google உதவி: branding'), 'https://support.google.com/cloud/answer/15549049'),
      ],
    ),
    GuideStep(
      id: 'cloud-audience',
      title: GuideText(en: 'Configure Audience and publish', ta: 'Audience அமைத்து publish செய்யவும்'),
      path: 'Google Auth Platform > Audience',
      summary: GuideText(
        en: 'Audience decides which Google accounts may connect, and whether the connection lasts.',
        ta: 'எந்த Google account-கள் இணைக்கலாம், இணைப்பு நீடிக்குமா என்பதை Audience தீர்மானிக்கிறது.',
      ),
      actions: [
        GuideText(en: 'Check that User type is External.', ta: 'User type External என்று உள்ளதா என்று பார்க்கவும்.'),
        GuideText(en: 'Under Publishing status, click Publish app and confirm.', ta: 'Publishing status-இல் Publish app-ஐ click செய்து உறுதி செய்யவும்.'),
        GuideText(en: 'Check that the status says In production.', ta: 'நிலை In production என்று உள்ளதா என்று பார்க்கவும்.'),
        GuideText(
          en: 'Only if you stay in Testing for a trial: under Test users, click Add users and add each Google account that will connect.',
          ta: 'சோதனைக்காக Testing-இலேயே வைத்தால் மட்டும்: Test users-இல் Add users-ஐ click செய்து, இணைக்கப் போகும் ஒவ்வொரு Google account-ஐயும் சேர்க்கவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/audience/01_audience.jpg',
          GuideText(
            en: 'User type External (1), Publish app (2) and Test users (3).',
            ta: 'User type External (1), Publish app (2), Test users (3).',
          ),
        ),
        GuideImage(
          '$_img/audience/02_testing_vs_production.jpg',
          GuideText(
            en: 'Testing ends each connection after seven days. In production it stays connected.',
            ta: 'Testing-இல் ஒவ்வொரு இணைப்பும் ஏழு நாட்களில் முடியும். In production-இல் இணைப்பு தொடரும்.',
          ),
        ),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'Why External?', ta: 'ஏன் External?'),
          GuideText(
            en: 'External allows any Google account, including gmail.com. Internal works only for accounts of one Google Workspace organization, so independent organizations with their own accounts could not connect.',
            ta: 'External என்றால் gmail.com உட்பட எந்த Google account-உம் இணைக்கலாம். Internal ஒரே Google Workspace organization-இன் account-களுக்கு மட்டுமே; தனித்தனி account உள்ள organization-கள் இணைக்க முடியாது.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Testing and In production', ta: 'Testing மற்றும் In production'),
          GuideText(
            en: 'Testing allows only listed test users (up to 100). In production, any Google account can connect.',
            ta: 'Testing-இல் பட்டியலில் உள்ள test user-கள் (100 வரை) மட்டுமே இணைக்கலாம். In production-இல் எந்த Google account-உம் இணைக்கலாம்.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.warning,
          GuideText(
            en: 'While an External app is in Testing, Google\'s refresh tokens expire after seven days. Uploads then stop and the app shows "Reconnect needed". Publish the app before real use.',
            ta: 'External app Testing நிலையில் இருக்கும்போது, Google-இன் refresh token ஏழு நாட்களில் காலாவதியாகும். அப்போது upload நின்று "Reconnect needed" என்று காட்டும். உண்மையான பயன்பாட்டுக்கு முன் app-ஐ publish செய்யவும்.',
          ),
        ),
        GuideNote(
          GuideNoteKind.info,
          GuideText(
            en: 'Accounts connected during Testing must reconnect once after you publish.',
            ta: 'Testing-இன் போது இணைத்த account-களை, publish செய்த பிறகு ஒருமுறை reconnect செய்யவும்.',
          ),
        ),
      ],
      expected: GuideText(en: 'User type is External and Publishing status is In production.', ta: 'User type External, Publishing status In production என்று இருக்கும்.'),
      mistake: GuideText(
        en: 'Forgetting to publish. Google then shows "Access blocked" to accounts that are not test users.',
        ta: 'Publish செய்ய மறப்பது. அப்போது test user அல்லாத account-களுக்கு Google "Access blocked" என்று காட்டும்.',
      ),
      links: [
        GuideLink(GuideText.same('Audience'), 'https://console.cloud.google.com/auth/audience'),
        GuideLink(GuideText(en: 'Google help: audience', ta: 'Google உதவி: audience'), 'https://support.google.com/cloud/answer/15549945'),
      ],
    ),
    GuideStep(
      id: 'cloud-data-access',
      title: GuideText(en: 'Configure Data Access', ta: 'Data Access-ஐ அமைக்கவும்'),
      path: 'Google Auth Platform > Data Access',
      summary: GuideText(
        en: 'This app requests exactly one permission: drive.file. It covers only the files the app creates or that are opened with it.',
        ta: 'இந்த app கேட்பது ஒரே ஒரு அனுமதி: drive.file. App உருவாக்கும் அல்லது app மூலம் திறக்கும் file-களுக்கு மட்டுமே இது பொருந்தும்.',
      ),
      actions: [
        GuideText(en: 'Click Add or remove scopes.', ta: 'Add or remove scopes-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Find the scope below in the list, or paste it under Manually add scopes.',
          ta: 'கீழே உள்ள scope-ஐ பட்டியலில் கண்டறியவும், அல்லது Manually add scopes-இல் paste செய்யவும்.',
        ),
        GuideText(en: 'Tick it, click Update, then Save.', ta: 'அதை tick செய்து, Update, பிறகு Save-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Check that it appears under non-sensitive scopes and that nothing else is listed.',
          ta: 'அது non-sensitive scopes-இன் கீழ் தெரிகிறதா, வேறு எதுவும் இல்லையா என்று பார்க்கவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/data_access/01_data_access.jpg',
          GuideText(
            en: 'Click Add or remove scopes (1), tick drive.file (2), then Update (3).',
            ta: 'Add or remove scopes (1) click செய்து, drive.file-ஐ tick செய்து (2), Update (3) click செய்யவும்.',
          ),
        ),
      ],
      copyValues: [
        GuideCopyValue(GuideText(en: 'Scope used by this app', ta: 'இந்த app பயன்படுத்தும் scope'), 'https://www.googleapis.com/auth/drive.file'),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'What drive.file means', ta: 'drive.file என்றால் என்ன?'),
          GuideText(
            en: 'The app can create folders and videos and manage those. It cannot list, read or change anything else in the Drive.',
            ta: 'App folder மற்றும் வீடியோக்களை உருவாக்கி, அவற்றை மட்டும் நிர்வகிக்க முடியும். Drive-இல் உள்ள வேறு எதையும் பார்க்கவோ மாற்றவோ முடியாது.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Are openid and email needed?', ta: 'openid, email தேவையா?'),
          GuideText(
            en: 'No. This app does not request them. It reads the connected account\'s email address through the Drive API.',
            ta: 'தேவையில்லை. இந்த app அவற்றைக் கேட்பதில்லை. இணைக்கப்பட்ட account-இன் email முகவரியை Drive API மூலம் தெரிந்துகொள்கிறது.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.security,
          GuideText(
            en: 'Do not add the drive or drive.readonly scopes. They open the whole Drive, are restricted by Google, and need a much stricter review.',
            ta: 'drive அல்லது drive.readonly scope-ஐ சேர்க்க வேண்டாம். அவை முழு Drive-ஐயும் திறக்கும்; Google அவற்றை restricted என்று வகைப்படுத்தி, மிகக் கடுமையான review கேட்கும்.',
          ),
        ),
      ],
      expected: GuideText(en: 'Only drive.file is listed.', ta: 'drive.file மட்டுமே பட்டியலில் இருக்கும்.'),
      mistake: GuideText(
        en: 'The scope is missing from the list when Google Drive API is not enabled in this project. Go back to step 4.',
        ta: 'இந்த project-இல் Google Drive API enable ஆகவில்லை என்றால் scope பட்டியலில் தெரியாது. படி 4-க்குத் திரும்பவும்.',
      ),
      links: [
        GuideLink(GuideText.same('Data Access'), 'https://console.cloud.google.com/auth/scopes'),
        GuideLink(GuideText(en: 'Google Drive API scopes', ta: 'Google Drive API scope-கள்'), 'https://developers.google.com/workspace/drive/api/guides/api-specific-auth'),
      ],
    ),
    GuideStep(
      id: 'cloud-oauth-client',
      title: GuideText(en: 'Create the OAuth client', ta: 'OAuth client-ஐ உருவாக்கவும்'),
      path: 'Google Auth Platform > Clients > Create client',
      summary: GuideText(
        en: 'The OAuth client identifies the app to Google. This app needs the type Web application, because sign-in runs in the browser and the server completes it with the secret.',
        ta: 'OAuth client, app-ஐ Google-க்கு அடையாளம் காட்டுகிறது. Sign-in browser-இல் நடந்து, server அதை secret மூலம் முடிப்பதால், Web application வகை தேவை.',
      ),
      actions: [
        GuideText(en: 'Click Create client.', ta: 'Create client-ஐ click செய்யவும்.'),
        GuideText(en: 'Application type: choose Web application.', ta: 'Application type: Web application-ஐ தேர்வு செய்யவும்.'),
        GuideText(en: 'Name: enter a name you will recognise, such as "Yoga app web".', ta: 'Name: "Yoga app web" போன்ற எளிதில் அடையாளம் காணும் பெயரைக் கொடுக்கவும்.'),
        GuideText(
          en: 'Under Authorized JavaScript origins, click Add URI and paste each address below exactly.',
          ta: 'Authorized JavaScript origins-இல் Add URI-ஐ click செய்து, கீழே உள்ள ஒவ்வொரு முகவரியையும் அப்படியே paste செய்யவும்.',
        ),
        GuideText(en: 'Leave Authorized redirect URIs empty and click Create.', ta: 'Authorized redirect URIs-ஐ காலியாக விட்டு, Create-ஐ click செய்யவும்.'),
      ],
      images: [
        GuideImage(
          '$_img/oauth_client/01_clients.jpg',
          GuideText(en: 'Open Clients (1) and click Create client (2).', ta: 'Clients-ஐ திறந்து (1), Create client-ஐ click செய்யவும் (2).'),
        ),
        GuideImage(
          '$_img/oauth_client/02_create_client.jpg',
          GuideText(
            en: 'Web application (1), name (2), JavaScript origins (3), redirect URIs left empty (4), Create (5).',
            ta: 'Web application (1), பெயர் (2), JavaScript origins (3), காலியான redirect URIs (4), Create (5).',
          ),
        ),
      ],
      showsOrigins: true,
      topics: [
        GuideTopic(
          GuideText(en: 'JavaScript origin or redirect URI?', ta: 'JavaScript origin-ஆ, redirect URI-யா?'),
          GuideText(
            en: 'A JavaScript origin is the website that opens Google\'s sign-in window, for example https://yogacompetition.in. A redirect URI is a page Google sends people back to. This app uses the sign-in window (pop-up mode), so there is no callback URL to register.',
            ta: 'JavaScript origin என்பது Google sign-in window-ஐ திறக்கும் website, உதாரணமாக https://yogacompetition.in. Redirect URI என்பது Google பயனரைத் திருப்பி அனுப்பும் பக்கம். இந்த app pop-up முறையைப் பயன்படுத்துவதால், பதிவு செய்ய callback URL எதுவும் இல்லை.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Why must it match exactly?', ta: 'ஏன் சரியாகப் பொருந்த வேண்டும்?'),
          GuideText(
            en: 'Google compares the scheme, domain and port. Use https, no path, no slash at the end and no wildcard (*). Otherwise Google shows "Error 400: origin_mismatch".',
            ta: 'Google scheme, domain, port மூன்றையும் ஒப்பிடும். https பயன்படுத்தவும்; path, கடைசியில் slash, wildcard (*) எதுவும் கூடாது. இல்லையெனில் "Error 400: origin_mismatch" வரும்.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Development (localhost)', ta: 'Development (localhost)'),
          GuideText(
            en: 'Developers add http://localhost and http://localhost with their port, for example http://localhost:5000. Use a separate OAuth client for development. The app\'s server accepts any localhost port, but Google needs the exact one.',
            ta: 'Developer-கள் http://localhost மற்றும் port-உடன் http://localhost:5000 போன்றதையும் சேர்க்க வேண்டும். Development-க்கு தனி OAuth client பயன்படுத்தவும். App server எந்த localhost port-ஐயும் ஏற்கும்; ஆனால் Google-க்கு சரியான port தேவை.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Using a different web address?', ta: 'வேறு web முகவரி பயன்படுத்துகிறீர்களா?'),
          GuideText(
            en: 'A new website address must also be added to GOOGLE_DRIVE_OAUTH_ALLOWED_ORIGINS on the server. Otherwise the app rejects the sign-in.',
            ta: 'புதிய website முகவரியை server-இல் உள்ள GOOGLE_DRIVE_OAUTH_ALLOWED_ORIGINS-இலும் சேர்க்க வேண்டும். இல்லையெனில் app sign-in-ஐ ஏற்காது.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.info,
          GuideText(
            en: 'Google says changes can take from 5 minutes to a few hours to work.',
            ta: 'மாற்றங்கள் நடைமுறைக்கு வர 5 நிமிடம் முதல் சில மணி நேரம் ஆகலாம் என்று Google கூறுகிறது.',
          ),
        ),
      ],
      expected: GuideText(en: 'Google shows the new Client ID and Client secret.', ta: 'புதிய Client ID, Client secret-ஐ Google காட்டும்.'),
      mistake: GuideText(
        en: 'Choosing Android or Desktop app as the type. The app\'s Google sign-in then does not work.',
        ta: 'Android அல்லது Desktop app வகையைத் தேர்வு செய்வது. அப்போது app-இன் Google sign-in வேலை செய்யாது.',
      ),
      links: [
        GuideLink(GuideText.same('Create client'), 'https://console.cloud.google.com/auth/clients/create'),
        GuideLink(GuideText(en: 'Google help: clients', ta: 'Google உதவி: clients'), 'https://support.google.com/cloud/answer/15549257'),
      ],
    ),
    GuideStep(
      id: 'cloud-credentials',
      title: GuideText(en: 'Store the OAuth credentials safely', ta: 'OAuth credentials-ஐ பாதுகாப்பாக சேமிக்கவும்'),
      path: 'OAuth client created > Set up Google sign-in (in the app)',
      summary: GuideText(
        en: 'Google shows the full Client secret only when the client is created. Save it in the app straight away.',
        ta: 'Client உருவாக்கும்போது மட்டுமே முழு Client secret-ஐ Google காட்டும். உடனே அதை app-இல் சேமிக்கவும்.',
      ),
      actions: [
        GuideText(en: 'Copy the Client ID and Client secret, or click Download JSON.', ta: 'Client ID, Client secret-ஐ copy செய்யவும், அல்லது Download JSON-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Keep Google\'s window open. In a new tab, open the app, click COMPETITIONS and create or edit a competition. Under Brochure, click Connect Google Drive. "Set up Google sign-in" opens the first time.',
          ta: 'Google window-ஐ மூட வேண்டாம். புதிய tab-இல் app-ஐ திறந்து, COMPETITIONS-இல் ஒரு competition-ஐ உருவாக்கவும் அல்லது edit செய்யவும். Brochure பகுதியின் கீழ் Connect Google Drive-ஐ click செய்யவும். முதல் முறை "Set up Google sign-in" திறக்கும்.',
        ),
        GuideText(
          en: 'Paste both values. Or paste the whole downloaded JSON into one box: the app fills in both.',
          ta: 'இரண்டையும் paste செய்யவும். அல்லது download செய்த JSON முழுவதையும் ஒரு பெட்டியில் paste செய்தால், app இரண்டையும் நிரப்பும்.',
        ),
        GuideText(en: 'Click Connect Google Drive.', ta: 'Connect Google Drive-ஐ click செய்யவும்.'),
        GuideText(
          en: 'Keep a copy only in a password manager and delete the downloaded JSON file.',
          ta: 'Password manager-இல் மட்டும் ஒரு நகலை வைத்து, download செய்த JSON file-ஐ delete செய்யவும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/oauth_client/03_client_created.jpg',
          GuideText(
            en: 'Copy the Client ID (1) and Client secret (2), or download the JSON (3). Example values.',
            ta: 'Client ID (1), Client secret (2) copy செய்யவும், அல்லது JSON download செய்யவும் (3). இவை உதாரண மதிப்புகள்.',
          ),
        ),
        GuideImage(
          '$_img/organization_connection/02_connect_button.jpg',
          GuideText(
            en: 'In the competition form: check the status (1), then click Connect Google Drive (2).',
            ta: 'Competition form-இல்: நிலையைப் பார்த்து (1), Connect Google Drive-ஐ click செய்யவும் (2).',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
        GuideImage(
          '$_img/organization_connection/03_first_time_setup.jpg',
          GuideText(
            en: 'In the app: paste the Client ID (1) and Client secret (2), then click Connect Google Drive (3).',
            ta: 'App-இல்: Client ID (1), Client secret (2) paste செய்து, Connect Google Drive (3) click செய்யவும்.',
          ),
          kind: GuideImageKind.appScreenshot,
        ),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'Where does the app keep the secret?', ta: 'App secret-ஐ எங்கே வைக்கிறது?'),
          GuideText(
            en: 'In the server database, encrypted and separate for each organization. It is never sent back to the browser. No environment variable is needed for it.',
            ta: 'Server database-இல் encrypt செய்து, ஒவ்வொரு organization-க்கும் தனியாக வைக்கிறது. Browser-க்கு ஒருபோதும் திருப்பி அனுப்பாது. இதற்கு environment variable தேவையில்லை.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'I lost the secret', ta: 'Secret தொலைந்துவிட்டது'),
          GuideText(
            en: 'Open the client in Google Auth Platform > Clients and click Add secret. Save the new one in the app under Manage > Change Google sign-in, test it, then disable the old one.',
            ta: 'Google Auth Platform > Clients-இல் client-ஐ திறந்து Add secret-ஐ click செய்யவும். புதியதை app-இல் Manage > Change Google sign-in-இல் சேமித்து, சோதித்த பிறகு பழையதை disable செய்யவும்.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Server backup', ta: 'Server backup'),
          GuideText(
            en: 'The server encrypts secrets with its own key. Whoever runs the server must back up that key; without it every organization has to enter its sign-in again and reconnect.',
            ta: 'Server தனது சொந்த key மூலம் secret-களை encrypt செய்கிறது. Server-ஐ நிர்வகிப்பவர் அந்த key-ஐ backup எடுக்க வேண்டும்; அது இல்லையெனில் எல்லா organization-களும் sign-in விவரங்களை மீண்டும் கொடுத்து reconnect செய்ய வேண்டும்.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.security,
          GuideText(
            en: 'Never put the Client secret in the Flutter app, in GitHub, in a screenshot, or in a chat or email.',
            ta: 'Client secret-ஐ Flutter app, GitHub, screenshot, chat, email எதிலும் போட வேண்டாம்.',
          ),
        ),
      ],
      expected: GuideText(en: 'The app accepts the details and shows Continue with Google.', ta: 'App விவரங்களை ஏற்று, Continue with Google-ஐ காட்டும்.'),
      mistake: GuideText(
        en: 'Closing Google\'s window before copying the secret. Afterwards Google shows only its last four characters.',
        ta: 'Secret-ஐ copy செய்யும் முன் Google window-ஐ மூடுவது. பிறகு கடைசி நான்கு எழுத்துகளை மட்டுமே Google காட்டும்.',
      ),
      links: [
        GuideLink(GuideText(en: 'Google help: clients and secrets', ta: 'Google உதவி: client மற்றும் secret'), 'https://support.google.com/cloud/answer/15549257'),
      ],
    ),
    GuideStep(
      id: 'cloud-connect',
      title: GuideText(en: 'Connect the Google account', ta: 'Google account-ஐ இணைக்கவும்'),
      path: 'Connect Google Drive > Continue with Google',
      summary: GuideText(
        en: 'Now connect the account from step 1. The app then creates the video folder in its Drive.',
        ta: 'இப்போது படி 1-இல் உள்ள account-ஐ இணைக்கவும். பிறகு app அதன் Drive-இல் வீடியோ folder-ஐ உருவாக்கும்.',
      ),
      actions: [
        GuideText(en: 'Click Continue with Google.', ta: 'Continue with Google-ஐ click செய்யவும்.'),
        GuideText(en: 'Choose the organization\'s Google account.', ta: 'Organization-இன் Google account-ஐ தேர்வு செய்யவும்.'),
        GuideText(
          en: 'Read the permission and click Continue or Allow.',
          ta: 'Permission-ஐ படித்து, Continue அல்லது Allow-ஐ click செய்யவும்.',
        ),
        GuideText(
          en: 'Wait until all steps are finished in the app, then click Done.',
          ta: 'App-இல் எல்லா படிகளும் முடியும் வரை காத்திருந்து, Done-ஐ click செய்யவும்.',
        ),
        GuideText(
          en: 'For a new competition, save it. The folder is created and the connection is completed at that moment.',
          ta: 'புதிய competition என்றால் அதை save செய்யவும். அப்போதுதான் folder உருவாகி இணைப்பு முழுமையாகும்.',
        ),
      ],
      images: [
        GuideImage(
          '$_img/organization_connection/04_continue_with_google.jpg',
          GuideText(en: 'Click Continue with Google (1).', ta: 'Continue with Google-ஐ click செய்யவும் (1).'),
          kind: GuideImageKind.appScreenshot,
        ),
        GuideImage(
          '$_img/organization_connection/06_grant_permission.jpg',
          GuideText(
            en: 'Check the app (1) and the permission (2), then click Continue or Allow (3).',
            ta: 'App (1), permission (2) சரிபார்த்து, Continue அல்லது Allow (3) click செய்யவும்.',
          ),
        ),
        GuideImage(
          '$_img/organization_connection/07_connection_progress.jpg',
          GuideText(en: 'All steps are complete (1). Click Done (2).', ta: 'எல்லா படிகளும் முடிந்தன (1). Done-ஐ click செய்யவும் (2).'),
          kind: GuideImageKind.appScreenshot,
        ),
      ],
      expected: GuideText(
        en: 'The competition shows Connected with the correct email address and folder.',
        ta: 'Competition-இல் Connected என்றும், சரியான email முகவரியும் folder-உம் தெரியும்.',
      ),
      mistake: GuideText(
        en: 'Choosing a personal account by habit. Check the email address before you click Continue.',
        ta: 'பழக்கத்தில் தனிப்பட்ட account-ஐ தேர்வு செய்வது. Continue-ஐ click செய்யும் முன் email முகவரியைப் பார்க்கவும்.',
      ),
    ),
    GuideStep(
      id: 'cloud-verify-publish',
      title: GuideText(en: 'Check verification and publishing', ta: 'Verification மற்றும் publish நிலையைச் சரிபார்க்கவும்'),
      path: 'Google Auth Platform > Verification Center',
      summary: GuideText(
        en: 'Go through the settings once more before real use.',
        ta: 'உண்மையான பயன்பாட்டுக்கு முன் எல்லா அமைப்புகளையும் ஒருமுறை சரிபார்க்கவும்.',
      ),
      actions: [
        GuideText(en: 'APIs & Services: Google Drive API is enabled.', ta: 'APIs & Services: Google Drive API enable ஆகியுள்ளது.'),
        GuideText(en: 'Clients: the type is Web application and every JavaScript origin is correct.', ta: 'Clients: வகை Web application; எல்லா JavaScript origin-களும் சரியாக உள்ளன.'),
        GuideText(en: 'Data Access: only drive.file is listed.', ta: 'Data Access: drive.file மட்டுமே உள்ளது.'),
        GuideText(en: 'Audience: External and In production. In Testing, the test accounts are added.', ta: 'Audience: External, In production. Testing என்றால் test account-கள் சேர்க்கப்பட்டுள்ளன.'),
        GuideText(en: 'Open Verification Center and follow anything Google asks for there.', ta: 'Verification Center-ஐ திறந்து, Google ஏதேனும் கேட்டால் அதைச் செய்யவும்.'),
        GuideText(en: 'Connect a Google account from a separate organization as a test.', ta: 'சோதனையாக வேறு organization-இன் Google account-ஐ இணைத்துப் பார்க்கவும்.'),
      ],
      images: [
        GuideImage(
          '$_img/verification/01_ready_check.jpg',
          GuideText(
            en: 'The settings to check before publishing, and where to find them.',
            ta: 'Publish செய்யும் முன் சரிபார்க்க வேண்டியவை, அவை இருக்கும் இடம்.',
          ),
        ),
      ],
      topics: [
        GuideTopic(
          GuideText(en: 'Does this app need Google\'s verification?', ta: 'இந்த app-க்கு Google verification தேவையா?'),
          GuideText(
            en: 'It depends on the scopes. drive.file is a non-sensitive scope, and Google says verification is not mandatory for apps that use only non-sensitive scopes. Brand verification is needed if you want your logo and app name shown. If Verification Center shows a request, follow it: Google\'s decision for your project applies.',
            ta: 'இது scope-ஐ பொறுத்தது. drive.file ஒரு non-sensitive scope. Non-sensitive scope மட்டும் பயன்படுத்தும் app-களுக்கு verification கட்டாயமில்லை என்று Google கூறுகிறது. Logo மற்றும் app பெயர் தெரிய வேண்டுமெனில் brand verification தேவை. Verification Center ஏதேனும் கேட்டால் அதைப் பின்பற்றவும்; உங்கள் project-க்கு Google-இன் முடிவே இறுதியானது.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Who can complete brand verification?', ta: 'Brand verification-ஐ யார் செய்ய முடியும்?'),
          GuideText(
            en: 'Only someone who can prove ownership of yogacompetition.in in Google Search Console, normally the application owner. Other organizations can skip it.',
            ta: 'Google Search Console-இல் yogacompetition.in-இன் உரிமையை நிரூபிக்கக்கூடியவர் மட்டுமே; பொதுவாக application owner. மற்ற organization-கள் இதைத் தவிர்க்கலாம்.',
          ),
        ),
        GuideTopic(
          GuideText(en: 'Keep the client in use', ta: 'Client-ஐ பயன்பாட்டில் வைக்கவும்'),
          GuideText(
            en: 'Google deletes OAuth clients that are not used for six months and sends an email 30 days before. A refresh token unused for six months also stops working.',
            ta: 'ஆறு மாதங்கள் பயன்படுத்தாத OAuth client-களை Google delete செய்யும்; 30 நாட்களுக்கு முன் email அனுப்பும். ஆறு மாதங்கள் பயன்படுத்தாத refresh token-உம் வேலை செய்யாது.',
          ),
        ),
      ],
      expected: GuideText(en: 'All settings are correct and the app is In production.', ta: 'எல்லா அமைப்புகளும் சரி; app In production நிலையில் உள்ளது.'),
      links: [
        GuideLink(GuideText.same('Verification Center'), 'https://console.cloud.google.com/auth/verification'),
        GuideLink(GuideText(en: 'Google help: verification', ta: 'Google உதவி: verification'), 'https://support.google.com/cloud/answer/13463073'),
        GuideLink(GuideText(en: 'Brand verification', ta: 'Brand verification'), 'https://developers.google.com/identity/protocols/oauth2/production-readiness/brand-verification'),
      ],
    ),
    GuideStep(
      id: 'cloud-test',
      title: GuideText(en: 'Test the complete connection', ta: 'முழு இணைப்பையும் சோதிக்கவும்'),
      path: 'Competition > Google Drive for video uploads',
      summary: GuideText(
        en: 'Test with two organizations and two Google accounts. The full checklist is at the end of this guide.',
        ta: 'இரண்டு organization, இரண்டு Google account வைத்து சோதிக்கவும். முழு checklist இந்த வழிகாட்டியின் இறுதியில் உள்ளது.',
      ),
      actions: [
        GuideText(en: 'In Organization A, connect Google account A and check the email address.', ta: 'Organization A-இல் Google account A-ஐ இணைத்து, email முகவரியைப் பார்க்கவும்.'),
        GuideText(en: 'In Organization B, connect Google account B.', ta: 'Organization B-இல் Google account B-ஐ இணைக்கவும்.'),
        GuideText(en: 'Open Manage in both. Each must list only its own account.', ta: 'இரண்டிலும் Manage-ஐ திறக்கவும். ஒவ்வொன்றும் தனது account-ஐ மட்டுமே காட்ட வேண்டும்.'),
        GuideText(en: 'Upload a short MP4 as a participant. Play it and download it.', ta: 'போட்டியாளராக ஒரு சிறிய MP4-ஐ upload செய்யவும். அதை play செய்து, download செய்யவும்.'),
        GuideText(en: 'Upload and view a photo. It must work as before.', ta: 'ஒரு photo-வை upload செய்து பார்க்கவும். முன்பு போலவே வேலை செய்ய வேண்டும்.'),
      ],
      images: [
        GuideImage(
          '$_img/verification/02_two_organizations.jpg',
          GuideText(
            en: 'Two organizations, two accounts, two separate folders.',
            ta: 'இரண்டு organization, இரண்டு account, இரண்டு தனி folder.',
          ),
        ),
        GuideImage(
          '$_img/troubleshooting/01_common_errors.jpg',
          GuideText(
            en: 'If Google shows an error, its code tells you which setting to fix.',
            ta: 'Google பிழை காட்டினால், எந்த அமைப்பைச் சரிசெய்ய வேண்டும் என்பதை அதன் code சொல்லும்.',
          ),
        ),
      ],
      notes: [
        GuideNote(
          GuideNoteKind.info,
          GuideText(
            en: 'If you manage only one organization, do the first, fourth and fifth actions.',
            ta: 'ஒரு organization மட்டும் இருந்தால், 1, 4, 5 ஆகிய செயல்களை மட்டும் செய்யவும்.',
          ),
        ),
      ],
      expected: GuideText(en: 'Every item in the final checklist is ticked.', ta: 'இறுதி checklist-இல் உள்ள எல்லாமே tick ஆகியிருக்கும்.'),
    ),
  ],
);
