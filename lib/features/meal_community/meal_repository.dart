import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_providers.dart';
import '../notifications/application/notification_center_controller.dart';

typedef MealJson = Map<String, dynamic>;
const mealCommunityEnabled = bool.fromEnvironment('MEAL_COMMUNITY_ENABLED');

abstract class MealCommunityApi {
  Future<dynamic> call(String action, [MealJson data = const {}]);
  Future<void> prepare();
  Future<String> upload(String id, Uint8List bytes);
  Future<Uint8List> image(
    String id, {
    bool feed = true,
    bool moderation = false,
  });
}

class SupabaseMealCommunityApi implements MealCommunityApi {
  SupabaseMealCommunityApi(this.client, this.owner);
  final SupabaseClient client;
  final String? owner;
  void checkOwner() {
    if (client.auth.currentUser?.id != owner) throw const SignedOutException();
  }

  @override
  Future<dynamic> call(String action, [MealJson data = const {}]) async {
    checkOwner();
    if (action == 'notification_settings') {
      final result = await client.rpc<dynamic>(
        'meal_notification_settings',
        params: {'p_values': data.isEmpty ? null : data},
      );
      checkOwner();
      return result;
    }
    final result = await client
        .rpc<dynamic>(
          'meal_community',
          params: {'p_action': action, 'p_data': data},
        )
        .retry(enabled: false);
    checkOwner();
    if (action == 'delete' || action == 'moderate') {
      // Durable server queue remains if the cleanup request fails.
      try {
        await client.functions.invoke(
          'meal-media',
          body: {'action': 'cleanup'},
        );
      } catch (_) {}
    }
    return result;
  }

  @override
  Future<void> prepare() async {
    checkOwner();
    await client.functions.invoke('meal-media', body: {'action': 'prepare'});
    checkOwner();
  }

  @override
  Future<String> upload(String id, Uint8List bytes) async {
    checkOwner();
    await client.functions.invoke(
      'meal-media',
      queryParameters: {'id': id},
      body: bytes,
      headers: {'Content-Type': 'image/png'},
    );
    checkOwner();
    return id;
  }

  @override
  Future<Uint8List> image(
    String id, {
    bool feed = true,
    bool moderation = false,
  }) async {
    checkOwner();
    final response = await client.functions.invoke(
      'meal-media',
      body: {
        'action': 'image',
        'id': id,
        'size': feed ? 'feed' : 'detail',
        'moderation': moderation,
      },
    );
    checkOwner();
    return response.data as Uint8List;
  }
}

final mealCommunityApiProvider = Provider<MealCommunityApi>((ref) {
  final owner = ref.watch(authStateProvider).value?.userId;
  final client = ref.watch(supabaseClientProvider);
  if (client == null) throw const BackendUnavailable('지금은 급식 자랑을 불러올 수 없어요.');
  return SupabaseMealCommunityApi(client, owner);
});
final mealImageProvider = FutureProvider.autoDispose
    .family<Uint8List, ({String id, bool feed, bool moderation})>(
      (ref, key) => ref
          .watch(mealCommunityApiProvider)
          .image(key.id, feed: key.feed, moderation: key.moderation),
    );

abstract class MealPhotoPicker {
  Future<Uint8List?> pick(ImageSource source);
}

class NativeMealPhotoPicker implements MealPhotoPicker {
  @override
  Future<Uint8List?> pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    if (await file.length() > 20 * 1024 * 1024) throw const FormatException();
    return prepareMealPhoto(await file.readAsBytes());
  }
}

// Camera JPEG/HEIC sizes do not predict the size of the sanitized PNG.
Future<Uint8List> prepareMealPhoto(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final w = descriptor.width, h = descriptor.height;
    final scale = math.min(1.0, 1600 / math.max(w, h));
    // Leave headroom for server re-encoding. On retry bound even raw RGBA
    // to 4.8 MB and always decode from the original, never the first PNG.
    final fallback = math.sqrt(1200000 / (w * h));
    for (final ratio in [scale, if (fallback < scale) fallback]) {
      final codec = await descriptor.instantiateCodec(
        targetWidth: math.max(1, (w * ratio).round()),
        targetHeight: math.max(1, (h * ratio).round()),
      );
      try {
        final frame = await codec.getNextFrame();
        try {
          final data = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (data != null &&
              data.lengthInBytes <= 5 * 1024 * 1024 &&
              (data.lengthInBytes <= 4 * 1024 * 1024 ||
                  ratio <= fallback)) {
            return data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            );
          }
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    }
    throw const FormatException();
  } finally {
    descriptor?.dispose();
    buffer.dispose();
  }
}

final mealPhotoPickerProvider = Provider<MealPhotoPicker>(
  (ref) => NativeMealPhotoPicker(),
);
String mealError(Object e) {
  final text = e.toString();
  for (final entry in {
    'OPERATOR_REQUIRED': '관리자만 이용할 수 있어요.',
    'REVIEW_CHANGED': '게시글이 수정되었어요. 다시 확인해 주세요.',
    'SCHOOL_REQUIRED': '학교를 먼저 설정해 주세요.',
    'INVALID_PUBLIC_NAME': '공개할 수 있는 닉네임으로 변경해 주세요.',
    'NICKNAME_REQUIRED': '닉네임을 먼저 설정해 주세요.',
    'TERMS_REQUIRED': '커뮤니티 이용 기준에 동의해 주세요.',
    'RESTRICTED': '현재 커뮤니티 이용이 제한되어 있어요. 문의하기에서 도움을 요청해 주세요.',
    'CONTENT_REJECTED': '개인정보, 링크 또는 부적절한 표현을 확인해 주세요.',
    'RATE_LIMIT': '잠시 후 다시 시도해 주세요.',
    'COMMUNITY_PAUSED': '급식 자랑을 잠시 준비하고 있어요.',
    'NOT_FOUND': '삭제되었거나 볼 수 없는 게시글이에요.',
    'SIGN_IN_REQUIRED': '로그인 후 이용해 주세요.',
  }.entries) {
    if (text.contains(entry.key)) return entry.value;
  }
  return '완료하지 못했어요. 연결을 확인하고 다시 시도해 주세요.';
}

// Muselry block_provider/review_provider invalidation pattern, adapted to all meal surfaces.
class MealVisibilityRevision extends Notifier<int> {
  @override
  int build() => 0;
  void changed() => state++;
}

final mealVisibilityRevisionProvider =
    NotifierProvider<MealVisibilityRevision, int>(MealVisibilityRevision.new);
Future<void> mealSetBlock(WidgetRef ref, String id, bool value) async {
  final api = ref.read(mealCommunityApiProvider);
  await api.call('block', {'id': id, 'value': value});
  if (!identical(api, ref.read(mealCommunityApiProvider))) {
    throw const SignedOutException();
  }
  ref.invalidate(mealImageProvider);
  ref.invalidate(notificationCenterProvider);
  ref.read(mealVisibilityRevisionProvider.notifier).changed();
}
