import 'dart:convert';
import 'dart:math';

/// Authorizes one phone at a time after explicit confirmation on the TV.
class CompanionPairing {
  CompanionPairing({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Random _random = Random.secure();
  String? _code;
  DateTime? _pairingDeadline;
  String? _pendingRequest;
  String? _session;
  DateTime? _sessionDeadline;
  int _attemptsLeft = 0;

  String openPairing() {
    closePairing();
    final code = _random.nextInt(1000000).toString().padLeft(6, '0');
    _code = code;
    _pairingDeadline = _now().add(const Duration(minutes: 2));
    _attemptsLeft = 5;
    return code;
  }

  /// Returns a private request ID to the phone. This ID grants no access.
  String? requestPairing(String code) {
    if (!_isCurrent(_pairingDeadline) || _attemptsLeft == 0 || _code == null) {
      return null;
    }
    _attemptsLeft--;
    if (code != _code) return null;
    _code = null;
    return _pendingRequest = _newToken();
  }

  /// Called only by the TV UI. The request ID becomes the session credential.
  bool approveOnTv() {
    final request = _pendingRequest;
    final approved = request != null && _isCurrent(_pairingDeadline);
    closePairing();
    if (!approved) return false;
    _session = request;
    _sessionDeadline = _now().add(const Duration(hours: 1));
    return true;
  }

  bool authorizes(String token) {
    return _isCurrent(_sessionDeadline) && token == _session;
  }

  void closePairing() {
    _code = null;
    _pairingDeadline = null;
    _pendingRequest = null;
    _attemptsLeft = 0;
  }

  void revoke() {
    closePairing();
    _session = null;
    _sessionDeadline = null;
  }

  bool _isCurrent(DateTime? deadline) =>
      deadline != null && _now().isBefore(deadline);

  String _newToken() =>
      base64UrlEncode(List<int>.generate(32, (_) => _random.nextInt(256)));
}
