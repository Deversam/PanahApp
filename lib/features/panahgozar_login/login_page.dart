// PanahGozar login (added 2026-12-31, modified from Hiddify GPL-3.0).
// Username+password against the PanahGozar app API (see APP_API.md in the
// panahgozar-app folder). The backend does not exist yet: on any failure the
// user gets a clear Persian error and can fall back to paste-link / QR import.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/panahgozar_login/subscription_mirrors.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Configurable at build time: --dart-define=PANAHGOZAR_API_BASE=https://...
/// An override replaces the ordered fallback list with that single base.
const _panahgozarApiBaseOverride = String.fromEnvironment('PANAHGOZAR_API_BASE');

/// Ordered login API bases: ParsPack CDN first, direct Netherlands HTTPS
/// second. The CDN can answer with an HTML upstream-error page (even with a
/// 401 status), so a base is only trusted when it returns real JSON.
const panahgozarApiBases = _panahgozarApiBaseOverride != ''
    ? <String>[_panahgozarApiBaseOverride]
    : <String>['https://panahgozar.cc.cd/app-api', 'https://77-90-61-18.sslip.io/app-api'];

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
  throw Exception(
    'سرویس ورود در دسترس نیست. اتصال اینترنت را بررسی کنید، '
    'یا با لینک اشتراک / QR وارد شوید.',
  );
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

    final isDark = theme.brightness == Brightness.dark;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFF0B3D2C), Color(0xFF06231A), Color(0xFF03150F)]
                  : const [Color(0xFFE7F8F0), Color(0xFFCDEEDD), Color(0xFFA9DFC6)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Card(
                    elevation: 0,
                    color: theme.colorScheme.surface.withValues(alpha: .92),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Image.asset('assets/images/panahgozar_logo.png', height: 120),
                          const SizedBox(height: 8),
                          Text(
                            'پناه‌گذر',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.displaySmall?.copyWith(fontFamily: 'Lalezar'),
                          ),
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
                              filled: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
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
                              filled: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
                              suffixIcon: IconButton(
                                icon: Icon(obscure.value ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                                onPressed: () => obscure.value = !obscure.value,
                              ),
                            ),
                          ),
                          if (error.value != null) ...[
                            const SizedBox(height: 12),
                            Text(error.value!, style: TextStyle(color: theme.colorScheme.error)),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: busy.value ? null : login,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: busy.value
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('ورود'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => showFallback.value = !showFallback.value,
                            child: const Text('ورود با لینک اشتراک یا QR'),
                          ),
                          if (showFallback.value) ...[
                            TextField(
                              controller: link,
                              textDirection: TextDirection.ltr,
                              minLines: 1,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'لینک اشتراک',
                                filled: true,
                                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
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
