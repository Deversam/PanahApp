// PanahGozar subscription mirror fallback (added 2026-12-31).
// The same subscription is reachable through several ordered mirrors
// (Iran server -> ParsPack CDN -> Netherlands -> GitHub blob, as supplied by
// the login backend in `subscription_urls`). When one mirror fails, the next
// is tried; whichever succeeds becomes the profile's URL.
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class PanahgozarSubscriptionMirrors {
  static const _secureKey = 'panahgozar_subscription_mirrors';

  /// The only PanahGozar subscription host evident in the client code
  /// (login API base). Other mirrors come from the backend list, never
  /// invented here.
  static const _iranHost = 'ir.panahgozar.cc.cd';
  static const _domainSuffix = '.panahgozar.cc.cd';

  static bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
  }

  /// [urls] trimmed, valid http(s) only, duplicates removed, order kept.
  static List<String> ordered(Iterable<String> urls) {
    final seen = <String>{};
    return [
      for (final url in urls.map((u) => u.trim()))
        if (_isHttpUrl(url) && seen.add(url)) url,
    ];
  }

  /// Mirrors derivable from a pasted subscription link: a link on another
  /// `*.panahgozar.cc.cd` host gets the Iran host first, same path/query.
  /// Any other link is returned alone (its mirrors must come from login).
  static List<String> derive(String url) {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !_isHttpUrl(trimmed)) return ordered([trimmed]);
    if (uri.host == _iranHost || !uri.host.endsWith(_domainSuffix)) return [trimmed];
    final iran = Uri(
      scheme: uri.scheme,
      userInfo: uri.userInfo,
      host: _iranHost,
      path: uri.path,
      query: uri.query.isEmpty ? null : uri.query,
      fragment: uri.fragment.isEmpty ? null : uri.fragment,
    );
    return ordered([iran.toString(), trimmed]);
  }

  /// Whether [url] belongs to the PanahGozar mirror set, so a mirror retry
  /// never overwrites an unrelated profile.
  static bool belongsTo(String url, List<String> mirrors) =>
      mirrors.contains(url.trim()) || (Uri.tryParse(url.trim())?.host.endsWith(_domainSuffix) ?? false);

  static Future<void> save(List<String> mirrors) async {
    final list = ordered(mirrors);
    if (list.isEmpty) return;
    await const FlutterSecureStorage().write(key: _secureKey, value: jsonEncode(list));
  }

  static Future<void> clear() async {
    await const FlutterSecureStorage().delete(key: _secureKey);
  }

  static Future<List<String>> load() async {
    try {
      final raw = await const FlutterSecureStorage().read(key: _secureKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return ordered(decoded.map((e) => e.toString()));
    } catch (_) {
      return const [];
    }
  }
}
