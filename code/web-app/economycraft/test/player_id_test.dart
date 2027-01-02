// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/player_id_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The player's row id is asked from the server once per account.
void main() {
  const rowIds = {'alex': 7, 'steve': 8};
  var isFailing = false;
  var idRequests = 0;

  http.Response respond(http.Request request) {
    final authId = request.url.queryParameters['user_id']?.split('.').last;
    idRequests++;
    return http.Response(
      jsonEncode(
        isFailing ? {'message': 'Server error'} : {'id': rowIds[authId]},
      ),
      isFailing ? 500 : 200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }

  String encodePart(Map<String, Object> part) =>
      base64Url.encode(utf8.encode(jsonEncode(part))).replaceAll('=', '');

  Future<void> signInAs(String authId) async {
    final expiresAt =
        DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/
        1000;
    final token =
        '${encodePart({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${encodePart({'sub': authId, 'exp': expiresAt})}.c2ln';
    await Supabase.instance.client.auth.recoverSession(
      jsonEncode({
        'access_token': token,
        'refresh_token': 'refresh',
        'token_type': 'bearer',
        'expires_in': 86400,
        'expires_at': expiresAt,
        'user': {
          'id': authId,
          'aud': 'authenticated',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://localhost',
      anonKey: 'test',
      httpClient: MockClient((request) async => respond(request)),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  setUp(() async {
    await signInAs('alex');
    SupabaseHelper.player.forgetPlayerIds();
    isFailing = false;
    idRequests = 0;
  });

  test('is asked for once, also by calls at the same time', () async {
    final player = SupabaseHelper.player;
    expect(await Future.wait([player.getPlayerId(), player.getPlayerId()]), [
      7,
      7,
    ]);
    expect(await player.getPlayerId(), 7);
    expect(idRequests, 1);
  });

  test('is asked for again after a failure', () async {
    isFailing = true;
    expect(await SupabaseHelper.player.getPlayerId(), 0);

    isFailing = false;
    expect(await SupabaseHelper.player.getPlayerId(), 7);
    expect(idRequests, 2);
  });

  test('is not shared with another account', () async {
    expect(await SupabaseHelper.player.getPlayerId(), 7);

    await signInAs('steve');
    expect(await SupabaseHelper.player.getPlayerId(), 8);
  });
}
