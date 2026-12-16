import 'dart:async';

import 'package:flutter/widgets.dart';

import '../di/injection.dart';
import '../services/app_audio_player_service.dart';

/// Sayfa (PageRoute) geçişlerinde çalan ses kaydını otomatik duraklatan rota gözlemcisi.
///
/// Anılar'dan Profil Detayı, Ses Kayıt Ekranı veya Bildirimler gibi yeni bir
/// sayfaya geçildiğinde (ya da bu sayfalardan geri dönüldüğünde) arka planda
/// sesin çalmaya devam etmesini engeller. Küçük diyalog/popup menülerde
/// (PageRoute olmayan rotalar) gereksiz kesinti yapmaz.
class AudioRouteObserver extends NavigatorObserver {
  void _pauseIfPageRoute(Route<dynamic>? route) {
    if (route is! PageRoute<dynamic>) return;
    if (!getIt.isRegistered<AppAudioPlayerService>()) return;
    unawaited(getIt<AppAudioPlayerService>().pause());
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null) {
      _pauseIfPageRoute(route);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _pauseIfPageRoute(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _pauseIfPageRoute(newRoute ?? oldRoute);
  }
}
