import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:legendstudy_app/features/school_exams/school_exams.dart';
import 'package:legendstudy_app/features/school_exams/school_exam_download.dart';
import 'package:pdfrx/pdfrx.dart';

import 'dart:ffi' show Abi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const dir = String.fromEnvironment('PRIVATE_STAGE');
  const mode = String.fromEnvironment('STAGE_ACTION');
  test('isolated Supabase wire contract', () async {
    final stage = Directory(dir);
    final cfg = jsonDecode(
      File('$dir/input.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final paths = <String>[];
    final versionFile = File('$dir/preview/files.json');
    final versions = mode == 'read'
        ? jsonDecode(versionFile.readAsStringSync()) as List
        : <dynamic>[];
    final mock = MockClient((req) async {
      final uri = req.url.path;
      http.Response reply(Object? obj) => http.Response.bytes(
        utf8.encode(jsonEncode(obj)),
        200,
        request: req,
        headers: {'content-type': 'application/json'},
      );
      if (uri.contains('/auth/v1/token')) {
        return reply({
          'access_token': 'local-fixture',
          'token_type': 'bearer',
          'refresh_token': 'local',
          'expires_in': 3600,
          'user': {
            'id': cfg['uid'],
            'aud': 'authenticated',
            'role': 'authenticated',
            'created_at': '2026-01-01T00:00:00Z',
          },
        });
      }
      if (uri.endsWith('school_exam_begin_upload')) {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        File('$dir/begin.json').writeAsStringSync(jsonEncode(body));
        for (var i = 0; i < (body['p_files'] as List).length; i++) {
          paths.add('local/$i.jpg');
        }
        return reply({'id': 'local', 'paths': paths});
      }
      if (uri.endsWith('school_exam_finish_upload')) {
        File('$dir/finish.json').writeAsStringSync(req.body);
        return http.Response('', 204, request: req);
      }
      if (uri.endsWith('school_exam_private_versions')) return reply(versions);
      if (uri.contains('/storage/v1/object/') && req.method == 'POST') {
        final index = paths.indexWhere((s) => uri.endsWith(s));
        expect(index, greaterThanOrEqualTo(0));
        final body = req.bodyBytes;
        final raw = File((cfg['paths'] as List)[index] as String)
            .readAsBytesSync();
        final start = latin1.decode(body).indexOf(latin1.decode(raw));
        expect(start, greaterThanOrEqualTo(0));
        File('$dir/upload$index.jpg')
            .writeAsBytesSync(body.sublist(start, start + raw.length));
        return reply({'Key': paths[index], 'Id': 'local'});
      }
      if (uri.contains('/storage/v1/object/') && req.method == 'GET') {
        final v = versions.singleWhere(
          (r) => uri.endsWith(r['path'] as String),
        ) as Map;
        return http.Response.bytes(
          File('$dir/preview/${v['kind']}${v['ordinal'] ?? ''}.pdf')
              .readAsBytesSync(),
          200,
        );
      }
      throw StateError(uri);
    });
    final client = SupabaseClient(
      'https://localhost.invalid',
      'fixture',
      httpClient: mock,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await client.auth.signInWithPassword(
      email: 'local@example.invalid',
      password: 'fixture',
    );
    final repo = SupabaseSchoolExamRepository(client);
    if (mode == 'upload') {
      final files = <SchoolExamFile>[];
      for (final path in cfg['paths'] as List) {
        final file = File(path as String);
        files.add(
          await SchoolExamFile.inspect(
            file.uri.pathSegments.last,
            file.readAsBytesSync(),
          ),
        );
      }
      await repo.submit(
        SchoolExamDraft(
          metadata: cfg['metadata'] as Map<String, dynamic>,
          files: files,
        ),
      );
      expect(File('${stage.path}/finish.json').existsSync(), isTrue);
    } else {
      Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
      final host =
          '${Platform.isMacOS ? 'mac' : 'linux'}-${Abi.current().toString().contains('arm64') ? 'arm64' : 'x64'}';
      final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
      final native =
          Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('/$host/$suffix'))
              .toList();
      expect(
        native,
        isNotEmpty,
        reason: 'Use the already-built local PDFium host asset',
      );
      Pdfrx.pdfiumModulePath = native.last.absolute.path;
      await pdfrxFlutterInitialize();
      final row = SchoolExamRecord({
        'id': 'local',
        'can_withdraw': true,
        'status': 'review_pending',
      });
      final available = await repo.versions(row);
      expect(available.first.kind, 'digital2');
      for (final version in available) {
        final file = await repo.fetchVersion(row, version);
        expect(file.hash, version.hash);
        final result = await SchoolExamDownloadService(
          save: (bytes, name) async {
            expect(bytes, file.bytes);
            return SchoolExamSaveResult.saved;
          },
        ).saveFreshPdf(file);
        expect(result, SchoolExamSaveResult.saved);
      }
    }
    await client.dispose();
  }, skip: dir.isEmpty);
}
