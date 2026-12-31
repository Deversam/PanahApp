// PanahGozar login (added 2026-12-31, modified from Hiddify GPL-3.0).
// Username+password against the PanahGozar app API (see APP_API.md in the
// panahgozar-app folder). The backend does not exist yet: on any failure the
// user gets a clear Persian error and can fall back to paste-link / QR import.
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/core/widget/panah_background.dart';
import 'package:hiddify/core/widget/panah_glass.dart';
import 'package:hiddify/features/panahgozar_login/subscription_mirrors.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pointycastle/export.dart' as pc;

/// Configurable at build time: --dart-define=PANAHGOZAR_API_BASE=https://...
/// An override replaces the ordered fallback list with that single base.
const _panahgozarApiBaseOverride = String.fromEnvironment('PANAHGOZAR_API_BASE');

/// Ordered login chain (امیر, 2026-12-31): 1) ParsPack CDN, 2) Iran server
/// (EzHost, HTTPS on 9444 with its Let's Encrypt cert), 3) Netherlands
/// direct HTTPS, 4) encrypted per-user blob on GitHub (see
/// _panahgozarGithubLogin). A base is only trusted when it returns real
/// JSON (the CDN can answer with an HTML upstream-error page).
const panahgozarApiBases = _panahgozarApiBaseOverride != ''
    ? <String>[_panahgozarApiBaseOverride]
    : <String>[
        'https://panahgozar.cc.cd/app-api',
        'https://185-141-133-29.sslip.io:9444/app-api',
        'https://77-90-61-18.sslip.io/app-api',
      ];

/// First (preferred) API base, kept for any external reference.
const panahgozarApiBase = 'https://panahgozar.cc.cd/app-api';

/// POSTs credentials to each API base in order until one answers with real
/// JSON. Network errors, timeouts, 5xx and non-JSON responses (e.g. a CDN
/// HTML error page) fall through to the next base. Only a real JSON
/// 401/403 means the credentials are wrong.
Future<Map<dynamic, dynamic>> _panahgozarLogin(String username, String password) async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
      responseType: ResponseType.plain,
      validateStatus: (_) => true,
    ),
  );
  for (final base in panahgozarApiBases) {
    Response<dynamic> res;
    try {
      res = await dio.post<dynamic>('$base/login', data: jsonEncode({'username': username, 'password': password}));
    } on DioException {
      continue; // network error / timeout: try the next base
    }
    Map<dynamic, dynamic>? data;
    final raw = res.data;
    if (raw is Map) {
      data = raw;
    } else if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) data = decoded;
      } on FormatException {
        data = null; // HTML / non-JSON body: not the real API, fall through
      }
    }
    if (data == null) continue;
    final status = res.statusCode ?? 0;
    if (status == 401 || status == 403 || data['error'] == 'invalid_credentials') {
      throw Exception('نام کاربری یا رمز عبور اشتباه است.');
    }
    if (status == 429) {
      throw Exception('تلاش‌های ورود زیاد شده است؛ کمی بعد دوباره امتحان کنید.');
    }
    if (status >= 200 && status < 300) return data;
    // 5xx or any other JSON error: try the next base.
  }
  // Last leg: encrypted per-user blob on GitHub.
  final fromGithub = await _panahgozarGithubLogin(username, password);
  if (fromGithub != null) return fromGithub;
  throw Exception(
    'سرویس ورود در دسترس نیست. اتصال اینترنت را بررسی کنید، '
    'یا با لینک اشتراک / QR وارد شوید.',
  );
}

/// GitHub fallback: fetches docs/login/SHA256.json from the public repo
/// and decrypts it locally (AES-256-GCM, PBKDF2-HMAC-SHA256 600k, key from
/// the password). The blob holds only subscription URLs — no token, no
/// plaintext configs. Returns null when the blob is missing/unreachable
/// or the password does not decrypt it.
Future<Map<dynamic, dynamic>?> _panahgozarGithubLogin(String username, String password) async {
  final name = crypto.sha256.convert(utf8.encode('panahgozar-login-v1:${username.trim().toLowerCase()}'));
  try {
    final res = await Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 15),
        responseType: ResponseType.plain,
        validateStatus: (_) => true,
      ),
    ).get<dynamic>('https://raw.githubusercontent.com/Deversam/PanahApp/main/docs/login/$name.json');
    if (res.statusCode != 200 || res.data is! String) return null;
    final blob = jsonDecode(res.data as String) as Map<dynamic, dynamic>;
    final salt = base64Decode(blob['salt'] as String);
    final nonce = base64Decode(blob['nonce'] as String);
    final ct = base64Decode(blob['ct'] as String);
    final iter = (blob['iter'] as num?)?.toInt() ?? 600000;
    final derivator = pc.PBKDF2KeyDerivator(pc.HMac(pc.SHA256Digest(), 64))
      ..init(pc.Pbkdf2Parameters(Uint8List.fromList(salt), iter, 32));
    final key = derivator.process(Uint8List.fromList(utf8.encode(password)));
    final cipher = pc.GCMBlockCipher(pc.AESEngine())
      ..init(
        false,
        pc.AEADParameters(pc.KeyParameter(key), 128, Uint8List.fromList(nonce), utf8.encode('panahgozar-login-v1')),
      );
    final plain = Uint8List(ct.length);
    var len = cipher.processBytes(Uint8List.fromList(ct), 0, ct.length, plain, 0);
    len += cipher.doFinal(plain, len);
    final data = jsonDecode(utf8.decode(plain.sublist(0, len)));
    return data is Map ? data : null;
  } catch (_) {
    return null; // missing blob, offline, or wrong password
  }
}

class PanahgozarLoginPage extends HookConsumerWidget {
  const PanahgozarLoginPage({super.key});

  /// Imports the subscription, trying each mirror in order until one
  /// succeeds (Iran -> ParsPack -> Netherlands -> GitHub, as ordered by the
  /// backend). The mirror list is kept for refresh fallback.
  Future<void> _importAndEnter(WidgetRef ref, List<String> subscriptionUrls) async {
    final mirrors = PanahgozarSubscriptionMirrors.ordered(subscriptionUrls);
    if (mirrors.isEmpty) throw Exception('لینک اشتراک معتبر نیست.');
    await PanahgozarSubscriptionMirrors.save(mirrors);
    Object? lastError;
    for (final url in mirrors) {
      await ref.read(addProfileNotifierProvider.notifier).addClipboard(url);
      final state = ref.read(addProfileNotifierProvider);
      if (!state.hasError) {
        await ref.read(Preferences.introCompleted.notifier).update(true);
        return;
      }
      lastError = state.error;
    }
    throw lastError ?? Exception('دریافت اشتراک از هیچ‌کدام از سرورها ممکن نشد.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final username = useTextEditingController();
    final password = useTextEditingController();
    final link = useTextEditingController();
    final busy = useState(false);
    final error = useState<String?>(null);
    final showFallback = useState(false);
    final obscure = useState(true);

    Future<void> run(Future<void> Function() action) async {
      if (busy.value) return;
      busy.value = true;
      error.value = null;
      try {
        await action();
      } catch (e) {
        error.value = e.toString().replaceFirst('Exception: ', '');
      } finally {
        busy.value = false;
      }
    }

    Future<void> login() => run(() async {
      final u = username.text.trim();
      final p = password.text;
      if (u.isEmpty || p.isEmpty) throw Exception('نام کاربری و رمز عبور را وارد کنید.');
      final data = await _panahgozarLogin(u, p);
      final token = data['token']?.toString();
      final sub = (data['subscription_url'] ?? data['subscriptionUrl'])?.toString();
      // Ordered mirrors (Iran -> ParsPack -> Netherlands -> GitHub); the
      // single subscription_url stays as the first/only entry for old backends.
      final rawMirrors = data['subscription_urls'] ?? data['subscriptionUrls'];
      final mirrors = PanahgozarSubscriptionMirrors.ordered([
        if (rawMirrors is List) ...rawMirrors.map((e) => e.toString()),
        if (sub != null && sub.isNotEmpty) sub,
      ]);
      if (mirrors.isEmpty) {
        throw Exception('اشتراکی برای این حساب پیدا نشد. با پشتیبانی در تماس باشید.');
      }
      if (token != null && token.isNotEmpty) {
        await const FlutterSecureStorage().write(key: 'panahgozar_token', value: token);
      }
      await _importAndEnter(ref, mirrors);
    });

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: PanahNightRoadBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: PanahStandardSurface(
                    // Content layer: standard material card (Apple HIG).
                    // Only the primary ورود button below is glass.
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(120),
                      bottom: Radius.circular(32),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(26, 34, 26, 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The kit wordmark (road exits right, never mirrored):
                          // dark variant on navy, light variant on paper.
                          Image.asset(
                            theme.brightness == Brightness.dark
                                ? 'assets/images/panahgozar_wordmark_dark.png'
                                : 'assets/images/panahgozar_wordmark_light.png',
                            height: 92,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'با نام کاربری و رمز عبور وارد شوید؛ سرویس‌ها خودکار به‌روز می‌شوند.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            controller: username,
                            textDirection: TextDirection.ltr,
                            autofillHints: const [AutofillHints.username],
                            decoration: const InputDecoration(
                              labelText: 'نام کاربری',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: password,
                            obscureText: obscure.value,
                            textDirection: TextDirection.ltr,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) => login(),
                            decoration: InputDecoration(
                              labelText: 'رمز عبور',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(obscure.value ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                                onPressed: () => obscure.value = !obscure.value,
                              ),
                            ),
                          ),
                          if (error.value != null) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.error_rounded, size: 19, color: theme.colorScheme.error),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(error.value!, style: TextStyle(color: theme.colorScheme.error)),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 16),
                          // The one primary action: blue-tinted Liquid
                          // Glass (HIG tint sparingly, on the background;
                          // glyph/text monochromatic white).
                          PanahInteractiveGlass(
                            borderRadius: BorderRadius.circular(999),
                            child: PanahGlassSurface(
                              tint: PanahTokens.blue,
                              borderRadius: BorderRadius.circular(999),
                              child: TextButton.icon(
                                onPressed: busy.value ? null : login,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(56),
                                  textStyle: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
                                ),
                                icon: busy.value
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.login_rounded),
                                label: const Text('ورود'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => showFallback.value = !showFallback.value,
                            icon: const Icon(Icons.link_rounded),
                            label: const Text('ورود با لینک اشتراک یا QR'),
                          ),
                          if (showFallback.value) ...[
                            TextField(
                              controller: link,
                              textDirection: TextDirection.ltr,
                              minLines: 1,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'لینک اشتراک',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.link_rounded),
                                    label: const Text('ثبت لینک'),
                                    onPressed: busy.value
                                        ? null
                                        : () => run(() async {
                                            if (link.text.trim().isEmpty) {
                                              throw Exception('لینک اشتراک را وارد کنید.');
                                            }
                                            await _importAndEnter(ref, PanahgozarSubscriptionMirrors.derive(link.text));
                                          }),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.qr_code_scanner_rounded),
                                    label: const Text('اسکن QR'),
                                    onPressed: busy.value
                                        ? null
                                        : () => run(() async {
                                            final code = await ref
                                                .read(dialogNotifierProvider.notifier)
                                                .showQrScanner();
                                            if (code == null || code.isEmpty) return;
                                            await _importAndEnter(ref, PanahgozarSubscriptionMirrors.derive(code));
                                          }),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 24),
                          Text(
                            'پناه‌گذر — متن‌باز تحت مجوز GPL-3.0',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
