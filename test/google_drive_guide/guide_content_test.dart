import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/data/guides/google_drive_guide_content.dart';
import 'package:yoga_champ/data/models/setup_guide_models.dart';

void main() {
  const guide = googleDriveSetupGuide;
  final steps = [...guide.userSection.steps, ...guide.adminSection.steps];

  Iterable<GuideText> texts() sync* {
    for (final s in [guide.userSection, guide.adminSection]) {
      yield* [s.title, s.audience, s.description];
    }
    for (final s in steps) {
      yield* [s.title, s.summary, ...s.actions, s.expected, if (s.mistake != null) s.mistake!];
      yield* s.images.map((i) => i.caption);
      yield* s.notes.map((n) => n.text);
      yield* s.topics.expand((t) => [t.title, t.body]);
      yield* s.links.map((l) => l.label);
    }
    yield* [...guide.faq, ...guide.troubleshooting].expand((t) => [t.title, t.body]);
    yield* guide.checklist;
  }

  test('7 connection steps and 13 first-time setup steps with unique ids', () {
    expect(guide.userSection.steps, hasLength(7));
    expect(guide.adminSection.steps, hasLength(13));
    expect(steps.map((s) => s.id).toSet(), hasLength(20));
  });

  test('the first-time setup runs in working order, and step references are right', () {
    expect(guide.adminSection.steps.map((s) => s.id), [
      'cloud-account', 'cloud-project', 'cloud-create-project', 'cloud-drive-api', 'cloud-auth-platform',
      'cloud-branding', 'cloud-audience', 'cloud-data-access', 'cloud-oauth-client', 'cloud-credentials',
      'cloud-connect', 'cloud-verify-publish', 'cloud-test',
    ]);
    // Other texts send the reader to "step 7" to publish the app.
    expect(guide.adminSection.steps[6].id, 'cloud-audience');
    expect(guide.sections(includeAdmin: true).first, guide.adminSection);
    final all = texts().map((t) => t.en).join('\n');
    expect(all, contains('step 7 of the start-to-finish guide'));
    expect(all, isNot(contains('Google Cloud guide')));
  });

  test('every step has a picture, and every picture is in the project and declared', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final step in steps) {
      expect(step.images, isNotEmpty, reason: step.id);
      for (final image in step.images) {
        expect(File(image.asset).existsSync(), isTrue, reason: image.asset);
        expect(pubspec, contains('${File(image.asset).parent.path.replaceAll(r'\', '/')}/'));
      }
    }
  });

  test('no unused pictures are shipped', () {
    final used = steps.expand((s) => s.images).map((i) => i.asset).toSet();
    final files = Directory('assets/images/google_drive_guide')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.replaceAll(r'\', '/'))
        .toSet();
    expect(files.difference(used), isEmpty);
  });

  test('every text exists in both languages', () {
    for (final t in texts()) {
      expect(t.en.trim(), isNotEmpty);
      expect(t.ta.trim(), isNotEmpty, reason: t.en);
    }
  });

  test('links are https pages of Google', () {
    for (final link in [...guide.links, ...steps.expand((s) => s.links)]) {
      final uri = Uri.parse(link.url);
      expect(uri.scheme, 'https');
      expect(uri.host, endsWith('google.com'));
    }
  });

  test('no real address or secret-looking value is in the guide', () {
    final all = texts().expand((t) => [t.en, t.ta]).join('\n') +
        steps.expand((s) => s.copyValues).map((v) => v.value).join('\n');
    expect(RegExp(r'[\w.]+@[\w-]+\.\w+').allMatches(all).map((m) => m[0]), isEmpty);
    expect(all, isNot(contains('GOCSPX-')));
    expect(RegExp(r'\d{9,}-\w+\.apps').hasMatch(all), isFalse);
  });

  test('only the drive.file permission is offered for copying', () {
    final scopes = steps.expand((s) => s.copyValues).map((v) => v.value).where((v) => v.contains('googleapis.com/auth'));
    expect(scopes, ['https://www.googleapis.com/auth/drive.file']);
  });

  test('origins: production, plus the address the app is open on', () {
    expect(googleDriveOrigins(Uri.parse('https://yogacompetition.in/#/x')), googleDriveProductionOrigins);
    expect(googleDriveOrigins(Uri.parse('http://localhost:60450/#/x')), contains('http://localhost:60450'));
  });

  test('Google Cloud section: organization and application admins only', () {
    for (final role in ['ORG_ADMIN', 'APPLICATION_ADMIN', 'BRANCH_ADMIN', 'SUPER_ADMIN']) {
      expect(canSeeGoogleCloudGuide(role), isTrue, reason: role);
    }
    for (final role in ['', 'JURY', 'VOLUNTEER', 'SPOT_REG_ADMIN', 'BRANCH_USER']) {
      expect(canSeeGoogleCloudGuide(role), isFalse, reason: role);
    }
  });
}
