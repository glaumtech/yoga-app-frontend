import '../models/setup_guide_models.dart';

/// Interface words shared by the guide screens and the PDF.
class GuideLabels {
  const GuideLabels._();

  static const contents = GuideText(en: 'Contents', ta: 'பொருளடக்கம்');
  static const whatToDo = GuideText(en: 'What to do', ta: 'செய்ய வேண்டியவை');
  static const copyThese = GuideText(en: 'Values to copy', ta: 'Copy செய்ய வேண்டியவை');
  static const origin = GuideText(en: 'Authorized JavaScript origin', ta: 'Authorized JavaScript origin');
  static const goodToKnow = GuideText(en: 'Good to know', ta: 'தெரிந்துகொள்ள வேண்டியவை');
  static const expected = GuideText(en: 'Expected result', ta: 'எதிர்பார்க்கும் முடிவு');
  static const mistake = GuideText(en: 'Common mistake', ta: 'பொதுவான தவறு');
  static const official = GuideText(en: 'Official Google pages', ta: 'அதிகாரப்பூர்வ Google பக்கங்கள்');
  static const faq = GuideText(en: 'Frequently asked questions', ta: 'அடிக்கடி கேட்கப்படும் கேள்விகள்');
  static const troubleshooting = GuideText(en: 'Troubleshooting', ta: 'சிக்கல்களும் தீர்வுகளும்');
  static const checklist = GuideText(en: 'Final verification checklist', ta: 'இறுதி சரிபார்ப்பு checklist');
  static const screenshot = GuideText(en: 'App screenshot (demo data)', ta: 'App screenshot (மாதிரி விவரங்கள்)');
  static const illustration = GuideText(en: 'Example illustration', ta: 'மாதிரி விளக்கப்படம்');

  static const search = GuideText(en: 'Search this guide', ta: 'வழிகாட்டியில் தேடவும்');
  static const clearSearch = GuideText(en: 'Clear search', ta: 'தேடலை அழிக்கவும்');
  static const noResults = GuideText(en: 'Nothing found. Try another word.', ta: 'எதுவும் கிடைக்கவில்லை. வேறு சொல்லை முயற்சிக்கவும்.');
  static const viewGuide = GuideText(en: 'View guide', ta: 'வழிகாட்டியைப் பார்க்கவும்');
  static const continueGuide = GuideText(en: 'Continue guide', ta: 'வழிகாட்டியைத் தொடரவும்');
  static const adminOnly = GuideText(en: 'Admins only', ta: 'Admin-களுக்கு மட்டும்');
  static const adminHint = GuideText(
    en: 'The first-time Google setup is done by an admin of your organization, who can see its guide here.',
    ta: 'முதல் முறை Google அமைப்பை உங்கள் organization-இன் Admin செய்வார். அதற்கான வழிகாட்டி அவருக்கு இங்கே தெரியும்.',
  );
  static const downloadComplete = GuideText(en: 'Download Complete Setup Guide (PDF)', ta: 'முழு வழிகாட்டியை Download செய்யவும் (PDF)');
  static const downloadUser = GuideText(en: 'Download User Guide (PDF)', ta: 'User Guide-ஐ Download செய்யவும் (PDF)');
  static const userOnly = GuideText(en: 'User guide only', ta: 'User guide மட்டும்');
  static const cloudOnly = GuideText(en: 'Start-to-finish guide only', ta: 'Start-to-finish guide மட்டும்');
  static const preparing = GuideText(en: 'Preparing the PDF…', ta: 'PDF தயாராகிறது…');
  static const pdfReady = GuideText(en: 'The PDF is ready.', ta: 'PDF தயார்.');
  static const pdfFailed = GuideText(en: 'The PDF could not be created. Try again.', ta: 'PDF-ஐ உருவாக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.');
  static const previous = GuideText(en: 'Previous', ta: 'முந்தையது');
  static const next = GuideText(en: 'Next', ta: 'அடுத்தது');
  static const finish = GuideText(en: 'Finish', ta: 'முடிக்கவும்');
  static const backToGuide = GuideText(en: 'Back to guide', ta: 'வழிகாட்டிக்குத் திரும்பவும்');
  static const markDone = GuideText(en: 'I have completed this step', ta: 'இந்தப் படியை முடித்துவிட்டேன்');
  static const copy = GuideText(en: 'Copy', ta: 'Copy');
  static const copied = GuideText(en: 'Copied', ta: 'Copy செய்யப்பட்டது');
  static const expandAll = GuideText(en: 'Expand all', ta: 'அனைத்தையும் திறக்கவும்');
  static const collapseAll = GuideText(en: 'Collapse all', ta: 'அனைத்தையும் மூடவும்');
  static const enlarge = GuideText(en: 'View full screen', ta: 'முழுத்திரையில் பார்க்கவும்');
  static const close = GuideText(en: 'Close', ta: 'மூடவும்');
  static const language = GuideText(en: 'Language', ta: 'மொழி');
  static const linkFailed = GuideText(en: 'The page could not be opened.', ta: 'பக்கத்தைத் திறக்க முடியவில்லை.');

  static GuideText step(int n, int total) => GuideText(en: 'Step $n of $total', ta: 'படி $n / $total');
  static GuideText steps(int n) => GuideText(en: '$n steps', ta: '$n படிகள்');
  static GuideText minutes(int n) => GuideText(en: 'About $n min', ta: 'சுமார் $n நிமிடம்');
  static GuideText progress(int done, int total) => GuideText(en: '$done of $total done', ta: '$done / $total முடிந்தது');
}
