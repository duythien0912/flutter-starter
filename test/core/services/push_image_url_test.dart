import 'dart:convert';

import 'package:app_starter/core/services/firebase_messaging_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Given a push whose navigation is a JSON string with an image,', () {
    test('when the image URL is read, then it comes from that JSON.', () {
      final data = <String, dynamic>{
        'navigation': jsonEncode({
          'deep_link': 'appstarter://notifications',
          'image': 'https://cdn.test/banner.png',
        }),
      };

      expect(
        FirebaseMessagingService.imageUrlFromData(data),
        'https://cdn.test/banner.png',
      );
    });
  });

  group('Given a push whose fcm_options is a JSON string with an image,', () {
    test('when the image URL is read, then it comes from fcm_options.', () {
      final data = <String, dynamic>{
        'fcm_options': jsonEncode({'image': 'https://cdn.test/fcm.png'}),
        'image_url': 'https://cdn.test/other.png',
      };

      expect(
        FirebaseMessagingService.imageUrlFromData(data),
        'https://cdn.test/fcm.png',
      );
    });
  });

  group('Given a push with plain-text navigation and no image,', () {
    test('when the image URL is read, then it is null.', () {
      final data = <String, dynamic>{'navigation': 'not json'};

      expect(FirebaseMessagingService.imageUrlFromData(data), isNull);
    });
  });
}
