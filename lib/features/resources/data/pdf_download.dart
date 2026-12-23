import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import 'ephemeral_pdf_loader.dart';
import 'trusted_resolver_client.dart';

class PdfDownloadPolicy {
  const PdfDownloadPolicy(
    this.state, {
    this.filename,
    this.digest,
    this.official,
  });
  final String state;
  final String? filename, digest;
  final Uri? official;
  static const pending = PdfDownloadPolicy('PENDING');
  static PdfDownloadPolicy parse(Object? value) {
    if (value is! Map<String, Object?>) return pending;
    final state = value['state'];
    final filename = value['filename'];
    final digest = value['sha256'];
    final official = value['official_url'];
    if (state == 'ALLOWED' &&
        filename is String &&
        RegExp(r'^[a-zA-Z0-9가-힣_() .-]{1,150}\.pdf$').hasMatch(filename) &&
        digest is String &&
        RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
      return PdfDownloadPolicy('ALLOWED', filename: filename, digest: digest);
    }
    if (state == 'OFFICIAL_LINK' && official is String) {
      final uri = Uri.tryParse(official);
      if (uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty &&
          !uri.hasFragment) {
        return PdfDownloadPolicy('OFFICIAL_LINK', official: uri);
      }
    }
    return state == 'VIEW_ONLY'
        ? const PdfDownloadPolicy('VIEW_ONLY')
        : pending;
  }
}

final pdfDownloadPolicyProvider = FutureProvider.autoDispose
    .family<PdfDownloadPolicy, String>((ref, id) async {
      try {
        final client = ref.watch(supabaseClientProvider);
        if (client == null) return PdfDownloadPolicy.pending;
        Future<PdfDownloadPolicy> policy(String rpc) async =>
            PdfDownloadPolicy.parse(
              await client
                  .rpc<Object?>(rpc, params: {'p_resource_id': id})
                  .timeout(const Duration(seconds: 3)),
            );
        try {
          return await policy('resource_download_policy_v2');
        } catch (_) {
          return await policy('resource_download_policy');
        }
      } catch (_) {
        return PdfDownloadPolicy.pending;
      }
    }, retry: (_, _) => null);

typedef SavePdf = Future<bool> Function(Uint8List bytes, String name);
final pdfDownloadServiceProvider = Provider<PdfDownloadService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return PdfDownloadService(
    (id) async => client == null
        ? null
        : (await client.functions.invoke(
            'resource-download',
            body: {'resource_id': id},
          )).data,
    (uri) => uri.host == 'wdown.ebsi.co.kr'
        ? loadMappedFile(uri)
        : loadEphemeralPdf(uri),
    (bytes, name) async =>
        await const MethodChannel('com.legendstudy.app/pdf-download')
            .invokeMethod<bool>('save', {'bytes': bytes, 'name': name}) ??
        false,
  );
});

/// Fresh server authorization on every attempt; never persists signed URLs.
class PdfDownloadService {
  PdfDownloadService(this.authorize, this.load, this.save);
  final Future<Object?> Function(String) authorize;
  final Future<Uint8List> Function(Uri) load;
  final SavePdf save;
  bool _busy = false;
  Future<bool> download(
    String id, {
    bool Function()? cancelled,
    void Function(String)? onSaved,
  }) async {
    if (_busy) throw StateError('busy');
    _busy = true;
    try {
      final reply = await authorize(id).timeout(const Duration(seconds: 30));
      if (reply is! Map<String, Object?> ||
          reply['resource_id'] != id ||
          reply['status'] != 'resolved') {
        throw StateError('denied');
      }
      final policy = PdfDownloadPolicy.parse(reply['policy']);
      final target = reply['target'];
      final permission = reply['policy'];
      final verified = permission is Map<String, Object?>
          ? permission['verified_pdf']
          : null;
      final uri = target is! String
          ? null
          : verified == null
          ? safeResolvedPdf(target)
          : verified == target &&
                RegExp(
                  r'^https://wdown[.]ebsi[.]co[.]kr/W61001/01exam/[0-9]{8}/go[123]/[a-zA-Z0-9_]+[.]pdf$',
                ).hasMatch(target)
          ? Uri.parse(target)
          : null;
      if (policy.state != 'ALLOWED' || uri == null) throw StateError('denied');
      if (cancelled?.call() == true) return false;
      final bytes = await load(uri);
      if (cancelled?.call() == true) return false;
      if (bytes.length > 32 * 1024 * 1024 ||
          bytes.length < 5 ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-' ||
          sha256.convert(bytes).toString() != policy.digest) {
        throw StateError('invalid_pdf');
      }
      final saved = await save(bytes, policy.filename!);
      if (saved) onSaved?.call(policy.filename!);
      return saved;
    } finally {
      _busy = false;
    }
  }
}
