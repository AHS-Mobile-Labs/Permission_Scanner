import 'package:flutter_test/flutter_test.dart';
import 'package:permission_scanner/services/notification_service.dart';

void main() {
  group('NotificationService', () {
    test('stableNotificationId is deterministic and non-negative 31-bit int', () {
      final id1 = NotificationService.stableNotificationId('com.example.app');
      final id2 = NotificationService.stableNotificationId('com.example.app');
      final id3 = NotificationService.stableNotificationId('com.other.app');

      expect(id1, equals(id2));
      expect(id1, isNot(equals(id3)));
      expect(id1, greaterThanOrEqualTo(0));
      expect(id1, lessThanOrEqualTo(0x7fffffff));
    });
  });
}
