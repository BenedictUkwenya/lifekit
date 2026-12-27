import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';

void main() {
  tearDown(() {
    AppCache.instance.onInvalidate = null;
    AppCache.instance.clear();
  });

  test('invalidate drops the value and tells the listener which key', () {
    final keys = <String>[];
    AppCache.instance.onInvalidate = keys.add;
    AppCache.instance.set('client_bookings', [1]);
    AppCache.instance.invalidate('client_bookings');
    expect(AppCache.instance.get('client_bookings'), isNull);
    expect(keys, ['client_bookings']);
  });

  test('invalidate works with no listener', () {
    AppCache.instance.set('wallet', 1);
    AppCache.instance.invalidate('wallet');
    expect(AppCache.instance.has('wallet'), isFalse);
  });
}
