import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/services/deep_links.dart';

void main() {
  const id = 'ca13191d-4f52-49f0-a95e-3e7a1b2c3d4e';

  test('reads the group id from both invite link forms', () {
    expect(DeepLinks.groupIdFrom(Uri.parse('lifekit://group/$id')), id);
    expect(DeepLinks.groupIdFrom(Uri.parse('https://www.lifekithub.com/g/$id')), id);
    expect(DeepLinks.groupIdFrom(Uri.parse('https://lifekithub.com/g/$id?ref=x')), id);
  });

  test('ignores other links', () {
    expect(DeepLinks.groupIdFrom(Uri.parse('io.supabase.lifekit://login-callback')), isNull);
    expect(DeepLinks.groupIdFrom(Uri.parse('https://www.lifekithub.com/plans')), isNull);
    expect(DeepLinks.groupIdFrom(Uri.parse('https://evil.com/g/$id')), isNull);
    expect(DeepLinks.groupIdFrom(Uri.parse('lifekit://group/not-an-id')), isNull);
  });

  test('invite url uses the website', () {
    expect(DeepLinks.groupInviteUrl(id), 'https://www.lifekithub.com/g/$id');
  });
}
