import 'package:latlong2/latlong.dart';

import '../../domain/entities/patient_entity.dart';
import '../bloc/tracker_map_state.dart';
import 'maplibre_geo_adapter.dart';

/// Başlangıç harita kamerası hedefinin hangi öncelik kaynağından üretildiğini belirtir.
enum InitialCameraSource {
  /// Seçili veya bildirimle gelen hastanın anlık konumu.
  selectedPatientLocation,

  /// Anlık konumu olmayan seçili hastanın güvenli bölge sınırları.
  selectedPatientSafeZones,

  /// Tam hasta listesi gelmeden önce dashboard özetinden alınan geçici ipucu.
  dashboardSummaryLocation,

  /// Güvenli bölge dışında alarm veren ilk hastanın konumu.
  alertPatientLocation,

  /// Takip edilen tek hastanın veya birbirine çok yakın hastaların konumu.
  patientLocation,

  /// Konumu olmayan ama güvenli bölgesi bulunan ilk hastanın alanı.
  patientSafeZones,

  /// Birbirinden uzak birden fazla hastayı birlikte kapsayan sınır kutusu.
  allPatientsBounds,

  /// Takipçinin kendi cihaz konumu.
  followerLocation,

  /// Hiçbir gerçek hedef bulunamadığında kullanılan Türkiye genel görünümü.
  fallbackCountry,
}

/// Haritanın ilk çiziminde veya otomatik odaklamada kullanılacak kamera hedefidir.
class InitialMapCameraTarget {
  /// Hedef merkez koordinatı.
  final LatLng center;

  /// Hedef yakınlaştırma seviyesi.
  final double zoom;

  /// Birden fazla noktayı veya güvenli bölgeyi kadraja almak için opsiyonel sınır kutusu.
  final MapGeoBounds? bounds;

  /// Bu hedefin seçildiği öncelik kaynağı.
  final InitialCameraSource source;

  /// Verilen kamera hedefini oluşturur.
  const InitialMapCameraTarget({
    required this.center,
    required this.zoom,
    this.bounds,
    required this.source,
  });

  /// Hedefin yalnızca varsayılan Türkiye fallback'i olup olmadığı.
  bool get isFallback => source == InitialCameraSource.fallbackCountry;
}

/// Harita ilk açıldığında kamerayı gereksiz yere Türkiye genelinden başlatıp
/// ani konum atlaması/tile yükleme sıçraması yaratmamak için en uygun başlangıç
/// hedefini 9 öncelik basamağında çözümleyen yardımcı sınıftır.
class InitialMapCameraResolver {
  /// Yalnızca statik sabit ve metotlar içerdiği için örneklenmesini engeller.
  InitialMapCameraResolver._();

  /// Hiçbir hedef bulunamadığında kullanılan Türkiye merkez koordinatı.
  static const LatLng turkeyFallbackCenter = LatLng(39.0, 35.2);

  /// Varsayılan Türkiye genel görünümü zoom seviyesi.
  static const double turkeyFallbackZoom = 4.8;

  /// Tek bir hastaya odaklanırken kullanılan varsayılan zoom seviyesi.
  static const double patientFocusZoom = 14.5;

  /// Takipçinin kendi konumuna odaklanırken kullanılan varsayılan zoom seviyesi.
  static const double followerFocusZoom = 13.5;

  /// Birden fazla hastayı tek nokta saymak için kullanılan mesafe eşiği (metre).
  static const double _minDistinctBoundsDistanceMeters = 50.0;

  /// Koordinat ofseti ve mesafe hesaplamalarında kullanılan yardımcı nesne.
  static const Distance _distance = Distance();

  /// Verilen [patient] hastasının tüm güvenli bölgelerini (ve varsa anlık
  /// konumunu) kapsayan coğrafi sınır kutusunu hesaplar.
  ///
  /// Hastanın tanımlı güvenli bölgesi yoksa `null` döndürür.
  static MapGeoBounds? safeZoneBoundsForPatient(PatientEntity patient) {
    if (!patient.hasSafeZones) return null;

    // Her güvenli bölgenin kuzey/doğu/güney/batı uç noktalarını bounds'a dahil et.
    final points = <LatLng>[
      for (final zone in patient.safeZones) ...[
        _distance.offset(zone.center, zone.radiusInMeters, 0),
        _distance.offset(zone.center, zone.radiusInMeters, 90),
        _distance.offset(zone.center, zone.radiusInMeters, 180),
        _distance.offset(zone.center, zone.radiusInMeters, 270),
      ],
      if (patient.currentLocation != null) patient.currentLocation!,
    ];

    return MapGeoBounds.fromPoints(points);
  }

  /// Mevcut [state] içinde fallback dışında gerçek bir kamera hedefi bulunup
  /// bulunmadığını kontrol eder.
  static bool hasAnyRealTarget(TrackerMapState state) {
    if (state.followerLocation != null) return true;
    return state.patients.any(
      (p) => p.currentLocation != null || p.hasSafeZones,
    );
  }

  /// Mevcut [mapState], opsiyonel [initialPatientId] ve [dashboardHintLocation]
  /// verilerine göre en uygun başlangıç kamera hedefini döndürür.
  ///
  /// Veri henüz yetersizse ve [allowFallback] değeri `false` ise `null`
  /// döndürerek haritanın boş/yanlış bir bölgede erken çizilmesini engeller.
  static InitialMapCameraTarget? resolve({
    required TrackerMapState mapState,
    String? initialPatientId,
    LatLng? dashboardHintLocation,
    bool allowFallback = false,
  }) {
    final hasExplicitPatientTarget =
        (initialPatientId != null && initialPatientId.isNotEmpty) ||
        mapState.selectedPatientId != null;

    // 1. Öncelik: Bildirimden veya seçimden gelen belirli bir hasta hedefi.
    if (hasExplicitPatientTarget) {
      final targetPatient = _findTargetPatient(
        mapState: mapState,
        initialPatientId: initialPatientId,
      );

      if (targetPatient != null) {
        if (targetPatient.currentLocation != null) {
          return InitialMapCameraTarget(
            center: targetPatient.currentLocation!,
            zoom: patientFocusZoom,
            source: InitialCameraSource.selectedPatientLocation,
          );
        }
        if (targetPatient.hasSafeZones) {
          final bounds = safeZoneBoundsForPatient(targetPatient)!;
          return InitialMapCameraTarget(
            center: bounds.center,
            zoom: patientFocusZoom,
            bounds: bounds,
            source: InitialCameraSource.selectedPatientSafeZones,
          );
        }
      } else if (mapState.patients.isEmpty &&
          initialPatientId != null &&
          dashboardHintLocation != null) {
        // Hasta listesi henüz yüklenmediyse dashboard özet konumunu geçici ipucu olarak kullan.
        return InitialMapCameraTarget(
          center: dashboardHintLocation,
          zoom: patientFocusZoom,
          source: InitialCameraSource.dashboardSummaryLocation,
        );
      } else if (initialPatientId != null && !allowFallback) {
        return null;
      }
    }

    // 2. Öncelik: Takipçinin kendi konumu mevcutsa doğrudan oraya odaklan.
    if (mapState.followerLocation != null) {
      return InitialMapCameraTarget(
        center: mapState.followerLocation!,
        zoom: followerFocusZoom,
        source: InitialCameraSource.followerLocation,
      );
    }

    // Takipçi konumu hâlâ çözümleniyorsa erken fallback yapmadan bekle.
    if (mapState.followerLocationStatus != FollowerLocationStatus.unavailable) {
      return null;
    }

    // 3. Öncelik: Takipçi konumu yoksa hastalara göre en anlamlı hedefi seç.
    if (mapState.patients.isNotEmpty) {
      final alertPatient = mapState.patients.cast<PatientEntity?>().firstWhere(
            (p) => p != null && p.isOutOfSafeZone && p.currentLocation != null,
            orElse: () => null,
          );
      if (alertPatient != null) {
        return InitialMapCameraTarget(
          center: alertPatient.currentLocation!,
          zoom: patientFocusZoom,
          source: InitialCameraSource.alertPatientLocation,
        );
      }

      final locations = mapState.patients
          .where((p) => p.currentLocation != null)
          .map((p) => p.currentLocation!)
          .toList();

      if (locations.length == 1) {
        return InitialMapCameraTarget(
          center: locations.first,
          zoom: patientFocusZoom,
          source: InitialCameraSource.patientLocation,
        );
      }

      if (locations.length > 1) {
        final first = locations.first;
        // Tüm hastalar 50m içindeyse bounds yerine tek merkezli zoom kullan.
        final allClose = locations.every(
          (loc) =>
              _distance.as(LengthUnit.Meter, first, loc) <=
              _minDistinctBoundsDistanceMeters,
        );
        if (allClose) {
          return InitialMapCameraTarget(
            center: first,
            zoom: patientFocusZoom,
            source: InitialCameraSource.patientLocation,
          );
        }

        final bounds = MapGeoBounds.fromPoints(locations);
        return InitialMapCameraTarget(
          center: bounds.center,
          zoom: 11.0,
          bounds: bounds,
          source: InitialCameraSource.allPatientsBounds,
        );
      }

      final safeZonePatient =
          mapState.patients.cast<PatientEntity?>().firstWhere(
                (p) => p != null && p.hasSafeZones,
                orElse: () => null,
              );
      if (safeZonePatient != null) {
        final bounds = safeZoneBoundsForPatient(safeZonePatient)!;
        return InitialMapCameraTarget(
          center: bounds.center,
          zoom: patientFocusZoom,
          bounds: bounds,
          source: InitialCameraSource.patientSafeZones,
        );
      }
    }

    // 4. Öncelik: Yükleme tamamlandıysa ve gerçek hedef yoksa Türkiye geneline düş.
    if (allowFallback) {
      return const InitialMapCameraTarget(
        center: turkeyFallbackCenter,
        zoom: turkeyFallbackZoom,
        source: InitialCameraSource.fallbackCountry,
      );
    }

    return null;
  }

  /// Önce seçili hastayı, yoksa [initialPatientId] ile eşleşen hastayı bulur.
  static PatientEntity? _findTargetPatient({
    required TrackerMapState mapState,
    String? initialPatientId,
  }) {
    final selected = mapState.selectedPatient;
    if (selected != null) return selected;

    if (initialPatientId == null || initialPatientId.isEmpty) return null;

    return mapState.patients.cast<PatientEntity?>().firstWhere(
          (p) => p?.id == initialPatientId,
          orElse: () => null,
        );
  }
}
