import 'package:connectivity_plus/connectivity_plus.dart';

/// Online/offline detection (used to trigger the sync of the offline queue).
class ConnectivityService {
  final Connectivity _connectivity;
  ConnectivityService([Connectivity? c]) : _connectivity = c ?? Connectivity();

  static bool _online(List<ConnectivityResult> r) =>
      r.any((e) => e != ConnectivityResult.none);

  Future<bool> isOnline() async => _online(await _connectivity.checkConnectivity());

  Stream<bool> get onChanged =>
      _connectivity.onConnectivityChanged.map(_online).distinct();
}
