import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/meal_community/meal_repository.dart';
import 'package:legendstudy_app/features/meal_community/meal_pages.dart';
import 'package:legendstudy_app/features/personal/personal_providers.dart';
import 'package:legendstudy_app/features/personal/domain/personal_models.dart';
import 'package:legendstudy_app/features/school/school_providers.dart';
import 'package:legendstudy_app/features/school/domain/school.dart';
import 'package:legendstudy_app/features/school/presentation/home_meal_card.dart';

const reviewUser = '00000000-0000-4000-8000-000000000001';

class LocalMealApi implements MealCommunityApi {
  LocalMealApi(this.user);
  final String user;
  Future<http.Response> request(
    String path,
    Object body, {
    bool binary = false,
  }) async {
    final r = await http.post(
      Uri.parse('http://127.0.0.1:8765$path'),
      headers: {
        'x-review-user': user,
        'Content-Type': binary ? 'image/png' : 'application/json',
      },
      body: binary ? body : jsonEncode(body),
    );
    if (r.statusCode != 200) throw Exception(r.body);
    return r;
  }

  @override
  Future<dynamic> call(String action, [MealJson data = const {}]) async =>
      jsonDecode(
        (await request('/rpc', {'action': action, 'data': data})).body,
      );
  @override
  Future<void> prepare() async {
    await request('/prepare', {});
  }

  @override
  Future<String> upload(String id, Uint8List bytes) async {
    await request('/upload/$id', bytes, binary: true);
    return id;
  }

  @override
  Future<Uint8List> image(
    String id, {
    bool feed = true,
    bool moderation = false,
  }) async => (await request('/image', {
    'id': id,
    'size': feed ? 'feed' : 'detail',
    'moderation': moderation,
  })).bodyBytes;
}

class ReviewSchool extends SchoolSelection {
  @override
  Future<School?> build() async => const School(
    officeCode: 'T10',
    schoolCode: '100001',
    name: '검수고등학교',
    schoolType: '고등학교',
    address: '합성 검수 데이터',
  );
}

void main() => runApp(const ReviewApp());

class ReviewApp extends StatefulWidget {
  const ReviewApp({super.key});
  @override
  State<ReviewApp> createState() => _ReviewAppState();
}

class _ReviewAppState extends State<ReviewApp> {
  String user = reviewUser;
  late final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (c, s) => Scaffold(
          appBar: AppBar(title: const Text('급식 자랑 · 격리 검수')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('합성 사용자 · 로컬 DB · 운영 서비스 연결 없음'),
              const SizedBox(height: 20),
              for (final e in {
                '/meals/community': '전국 급식 자랑',
                '/mine': '내 게시글',
                '/write': '사진 작성',
                '/admin': '관리자 검수',
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FilledButton(
                    onPressed: () => c.push(e.key),
                    child: Text(e.value),
                  ),
                ),
              DropdownButton<String>(
                value: user,
                items: [
                  for (var n = 1; n <= 3; n++)
                    DropdownMenuItem(
                      value: '00000000-0000-4000-8000-00000000000$n',
                      child: Text(n == 3 ? '관리자' : '학생$n'),
                    ),
                ],
                onChanged: (v) => setState(() => user = v!),
              ),
              MealSummary(
                meals: const [
                  Meal(
                    date: '20261212',
                    mealType: '중식',
                    menuItems: ['찰현미밥', '미역국', '닭갈비', '달걀말이', '배추김치'],
                  ),
                ],
                schoolName: '검수고등학교',
                now: DateTime.utc(2026, 12, 12, 3),
              ),
            ],
          ),
        ),
      ),
      GoRoute(
        path: '/meals/community',
        builder: (_, _) => const MealFeedPage(),
      ),
      GoRoute(
        path: '/mine',
        builder: (_, _) => const MealFeedPage(initialScope: 'mine'),
      ),
      GoRoute(path: '/write', builder: (_, _) => const MealComposePage()),
      GoRoute(path: '/admin', builder: (_, _) => const MealAdminPage()),
      GoRoute(
        path: '/feedback',
        builder: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('문의하기')),
          body: const Center(child: Text('검수판에서는 운영 문의를 전송하지 않습니다.')),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => ProviderScope(
    key: ValueKey(user),
    overrides: [
      authStateProvider.overrideWith((ref) => Stream.value(AuthStatus(user))),
      currentProfileProvider.overrideWith(
        (ref) async => UserProfile(
          id: user,
          displayName: '학생${user.substring(user.length - 1)}',
          neisOfficeCode: 'T10',
          neisSchoolCode: '100001',
        ),
      ),
      schoolSelectionProvider.overrideWith(ReviewSchool.new),
      mealCommunityApiProvider.overrideWithValue(LocalMealApi(user)),
    ],
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}
