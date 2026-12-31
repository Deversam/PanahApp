import 'dart:async';

import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/model/connection_health.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// PanahGozar auto-connect / repair: «هرجور شده کاربر رو وصل کنه».
///
/// When the user asked to connect but the tunnel does not carry traffic
/// (stuck Connecting/Waiting, NoAvailableProxies, or Connected with a dead
/// pick), this cycles through everything the app can change on its own:
///
/// 1. URL-test every server (all protocols) and switch to the fastest
///    ("lowest") group;
/// 2. each individual server, protocol-diverse first (one of each type —
///    Reality, WS, gRPC, Hysteria, … — before repeats), best delay first;
/// 3. the balance group, then alternate auto modes (first-alive, stable);
/// 4. desktop only: the other service mode (TUN <-> system proxy);
/// 5. alternate remote-DNS presets;
/// 6. a full core restart on the fastest group.
///
/// Guards: one repair per connect session, hard attempt/deadline caps, a
/// cooldown before it may run again, and a user disconnect (or turning the
/// preference off) cancels it immediately. Original settings are restored
/// when nothing worked, so a failed repair never leaves the app worse off.
/// Manual flow is untouched: with a healthy connection this never runs.
enum AutoConnectPhase { idle, testing, repairing, connected, failed }

class AutoConnectState {
  const AutoConnectState({this.phase = AutoConnectPhase.idle, this.attempt = 0, this.serverName});

  final AutoConnectPhase phase;
  final int attempt;
  final String? serverName;

  bool get active => phase == AutoConnectPhase.testing || phase == AutoConnectPhase.repairing;
}

final autoConnectNotifierProvider = NotifierProvider<AutoConnectNotifier, AutoConnectState>(AutoConnectNotifier.new);

class AutoConnectNotifier extends Notifier<AutoConnectState> with AppLogger {
  static const _grace = Duration(seconds: 15);
  static const _degradedGrace = Duration(seconds: 10);
  static const _stepWait = Duration(seconds: 8);
  static const _modeWait = Duration(seconds: 25);
  static const _maxAttempts = 14;
  static const _maxServers = 8;
  static const _deadline = Duration(minutes: 4);
  static const _cooldown = Duration(minutes: 5);

  int _generation = 0;
  Timer? _timer;
  bool _repairing = false;
  bool _sessionDone = false;
  DateTime? _cooldownUntil;

  @override
  AutoConnectState build() {
    ref.onDispose(() => _timer?.cancel());
    ref.listen(connectionNotifierProvider, (previous, next) => _onStatus(next.value));
    ref.listen(Preferences.startedByUser, (_, started) {
      if (!started) _cancel();
    });
    ref.listen(Preferences.autoRepair, (_, enabled) {
      if (!enabled) _cancel();
    });
    return const AutoConnectState();
  }

  void _cancel() {
    _generation++;
    _timer?.cancel();
    _timer = null;
    _sessionDone = false;
    if (state.active) state = const AutoConnectState();
  }

  void _onStatus(ConnectionStatus? status) {
    if (status == null || !ref.read(Preferences.autoRepair)) return;
    switch (status) {
      case Disconnected() || Disconnecting():
        // a new connect tap is a new session; repair may run again for it
        if (!_repairing) _sessionDone = false;
        _timer?.cancel();
      case Connecting() || Waiting() || NoAvailableProxies():
        _schedule(_grace);
      case Connected():
        // connected but the pick/hop is dead: traffic does not get through
        if (ref.read(connectionHealthProvider)?.degraded ?? false) _schedule(_degradedGrace);
      case HotReloading():
        break;
    }
  }

  void _schedule(Duration after) {
    if (_repairing || _sessionDone || _timer != null) return;
    if (!ref.read(Preferences.startedByUser)) return;
    final cooldown = _cooldownUntil;
    if (cooldown != null && DateTime.now().isBefore(cooldown)) return;
    final generation = _generation;
    _timer = Timer(after, () {
      _timer = null;
      if (generation == _generation) unawaited(_repair(generation));
    });
  }

  bool _alive(int generation) =>
      generation == _generation && ref.read(Preferences.startedByUser) && ref.read(Preferences.autoRepair);

  /// Traffic really gets through: core connected and the chosen server's
  /// URL test (the existing core health check) answers.
  bool get _healthy {
    final status = ref.read(connectionNotifierProvider).value;
    if (status is! Connected) return false;
    final health = ref.read(connectionHealthProvider);
    if (health != null) return !health.degraded && health.pick == HealthState.ok;
    final delay = ref.read(activeProxyNotifierProvider).value?.urlTestDelay ?? 0;
    return ConnectionConst.isValidDelay(delay);
  }

  Future<bool> _waitHealthy(int generation, Duration timeout) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      if (!_alive(generation)) return false;
      if (_healthy) return true;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    return _healthy;
  }

  Future<void> _repair(int generation) async {
    if (_repairing || _healthy) return;
    _repairing = true;
    _sessionDone = true;
    final deadline = DateTime.now().add(_deadline);
    var attempt = 0;
    final t = ref.read(translationsProvider).requireValue;
    final originalMode = ref.read(ConfigOptions.serviceMode);
    final originalDns = ref.read(ConfigOptions.remoteDnsAddress);
    final originalAuto = ref.read(ConfigOptions.defaultProxy);
    String? mainGroup;
    var succeeded = false;

    Future<bool> step(String? serverName, Future<void> Function() action, Duration wait) async {
      if (!_alive(generation) || attempt >= _maxAttempts || DateTime.now().isAfter(deadline)) return false;
      attempt++;
      state = AutoConnectState(phase: AutoConnectPhase.repairing, attempt: attempt, serverName: serverName);
      loggy.info("auto-repair attempt $attempt: ${serverName ?? 'mode/dns'}");
      try {
        await action();
      } catch (e) {
        loggy.warning("auto-repair step failed", e);
      }
      return _waitHealthy(generation, wait);
    }

    try {
      state = const AutoConnectState(phase: AutoConnectPhase.testing);
      ref.read(inAppNotificationControllerProvider).showInfoToast(t.connection.autoRepair.testing);
      final proxies = ref.read(proxyRepositoryProvider);
      final list = ref.read(mainOutboundsNotifierProvider).value;
      mainGroup = list?.items.firstOrNull?.tag;

      // 1) test every protocol/server, then take the fastest group
      await proxies.urlTest(mainGroup ?? '').run();
      if (await _waitHealthy(generation, _stepWait)) {
        succeeded = true;
      } else if (mainGroup != null &&
          await step(t.connection.health.fastest, () async {
            await proxies.selectProxy(mainGroup!, lowestGroupTag).run();
            await proxies.urlTest(lowestGroupTag).run();
          }, _stepWait)) {
        succeeded = true;
      }

      // 2) individual servers, one of each protocol type first
      if (!succeeded && mainGroup != null) {
        for (final candidate in await _candidates(mainGroup)) {
          if (await step(candidate.name, () => proxies.selectProxy(mainGroup!, candidate.tag).run(), _stepWait)) {
            succeeded = true;
            break;
          }
          if (!_alive(generation)) break;
        }
      }

      // 3) balance group + alternate auto strategies
      if (!succeeded && mainGroup != null) {
        succeeded = await step(
          balanceGroupTag,
          () => proxies.selectProxy(mainGroup!, balanceGroupTag).run(),
          _stepWait,
        );
      }
      for (final mode in [DefaultProxy.firstAlive, DefaultProxy.stable]) {
        if (succeeded || !_alive(generation)) break;
        succeeded = await step(mode.key, () async {
          await ref.read(mainOutboundsNotifierProvider.notifier).chooseAutoMode(mode);
        }, _stepWait);
      }

      // 4) desktop: the other service mode (TUN <-> system proxy)
      if (!succeeded && PlatformUtils.isDesktop && _alive(generation)) {
        final alternate = originalMode == ServiceMode.tun ? ServiceMode.systemProxy : ServiceMode.tun;
        if (ServiceMode.choices.contains(alternate)) {
          succeeded = await step(alternate.key, () async {
            await ref.read(ConfigOptions.serviceMode.notifier).update(alternate);
            await _reconnect();
          }, _modeWait);
        }
      }

      // 5) alternate remote DNS presets
      for (final dns in ['https://dns.cloudflare.com/dns-query', 'tcp://1.1.1.1', 'tcp://8.8.8.8']) {
        if (succeeded || !_alive(generation) || dns == originalDns) continue;
        succeeded = await step('DNS', () async {
          await ref.read(ConfigOptions.remoteDnsAddress.notifier).update(dns);
          await _reconnect();
        }, _modeWait);
      }

      // 6) last resort: full core restart on the fastest group
      if (!succeeded && _alive(generation)) {
        succeeded = await step(t.connection.health.fastest, () async {
          if (mainGroup != null) await proxies.selectProxy(mainGroup, lowestGroupTag).run();
          await _reconnect(restart: true);
        }, _modeWait);
      }
    } catch (e, st) {
      loggy.error("auto-repair failed", e, st);
    } finally {
      _repairing = false;
      _cooldownUntil = DateTime.now().add(_cooldown);
      if (!_alive(generation)) {
        state = const AutoConnectState();
      } else if (succeeded || _healthy) {
        state = AutoConnectState(phase: AutoConnectPhase.connected, attempt: attempt);
        ref.read(inAppNotificationControllerProvider).showInfoToast(t.connection.autoRepair.connected);
      } else {
        // leave the app as it was found
        await _restore(originalMode, originalDns, originalAuto, mainGroup);
        state = AutoConnectState(phase: AutoConnectPhase.failed, attempt: attempt);
        ref.read(inAppNotificationControllerProvider).showErrorToast(t.connection.autoRepair.failed);
      }
    }
  }

  Future<void> _reconnect({bool restart = false}) async {
    final profile = await ref.read(activeProfileProvider.future);
    if (profile != null) {
      await ref.read(connectionNotifierProvider.notifier).reconnect(profile, restart: restart);
    }
  }

  Future<void> _restore(ServiceMode mode, String dns, DefaultProxy auto, String? mainGroup) async {
    try {
      if (ref.read(ConfigOptions.serviceMode) != mode) {
        await ref.read(ConfigOptions.serviceMode.notifier).update(mode);
      }
      if (ref.read(ConfigOptions.remoteDnsAddress) != dns) {
        await ref.read(ConfigOptions.remoteDnsAddress.notifier).update(dns);
      }
      if (ref.read(ConfigOptions.defaultProxy) != auto) {
        await ref.read(mainOutboundsNotifierProvider.notifier).chooseAutoMode(auto);
      } else if (mainGroup != null) {
        await ref.read(proxyRepositoryProvider).selectProxy(mainGroup, lowestGroupTag).run();
      }
    } catch (e) {
      loggy.warning("auto-repair restore failed", e);
    }
  }

  /// Servers of the main group worth trying one by one: visible, valid,
  /// protocol-diverse (first of each type first), best known delay first.
  Future<List<OutboundInfo>> _candidates(String mainGroup) async {
    OutboundGroupList? list;
    try {
      list = await ref
          .read(proxyRepositoryProvider)
          .watchProxies()
          .map((event) => event.getOrElse((_) => OutboundGroupList()))
          .firstWhere((l) => l.items.isNotEmpty)
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      return const [];
    }
    final items = list.items.where((g) => g.tag == mainGroup).firstOrNull?.items ?? const <OutboundInfo>[];
    final servers = items.where((e) => !e.isGroup && e.isVisible && !e.isInvalid).toList()
      ..sort((a, b) {
        int rank(OutboundInfo e) => ConnectionConst.isValidDelay(e.urlTestDelay)
            ? 0
            : e.urlTestDelay == 0
            ? 1
            : 2;
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.urlTestDelay.compareTo(b.urlTestDelay);
      });
    final seenTypes = <String>{};
    final diverse = <OutboundInfo>[];
    final rest = <OutboundInfo>[];
    for (final server in servers) {
      (seenTypes.add(server.type) ? diverse : rest).add(server);
    }
    return [...diverse, ...rest].take(_maxServers).toList();
  }
}
