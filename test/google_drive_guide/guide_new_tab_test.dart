import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/presentation/screens/help/google_drive_guide/google_drive_guide_screen.dart';

void main() {
  test('new tab address is the guide route of this web app', () {
    expect(
      googleDriveGuideUri(Uri.parse('https://yogacompetition.in/?x=1#/admin/competitions/create')).toString(),
      'https://yogacompetition.in/#/help/google-drive-guide',
    );
    expect(
      googleDriveGuideUri(Uri.parse('http://localhost:5000/#/admin/competitions/create')).toString(),
      'http://localhost:5000/#/help/google-drive-guide',
    );
  });
}
