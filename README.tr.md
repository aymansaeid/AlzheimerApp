<div align="center">

<p>
  <a href="README.md">English</a> | <b>Türkçe</b>
</p>

<img src="mobile/assets/icon/app_icon.png" alt="AlzCare Logo" width="110" />

# AlzCare

**Alzheimer hastaları ve bakım veren yakınları için geliştirilmiş, erişilebilir, gerçek zamanlı güvenlik, ilaç takibi ve hafıza destek platformu: Flutter mobil uygulaması + .NET 10 backend.**

<p>
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-%5E3.11.4-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Android-API%2024%2B-3DDC84?logo=android&logoColor=white" alt="Android API 24+" />
  <img src="https://img.shields.io/badge/iOS-15.0%2B-000000?logo=apple&logoColor=white" alt="iOS 15.0+" />
  <img src="https://img.shields.io/badge/State-BLoC%20%2F%20Cubit-6A5ACD" alt="BLoC / Cubit" />
  <img src="https://img.shields.io/badge/Architecture-Clean%20Architecture-2E8B57" alt="Clean Architecture" />
  <img src="https://img.shields.io/badge/Maps-MapLibre%20GL-396CB2" alt="MapLibre GL" />
  <img src="https://img.shields.io/badge/Realtime-SignalR-512BD4?logo=dotnet&logoColor=white" alt="SignalR" />
  <img src="https://img.shields.io/badge/Push%20%26%20Storage-Firebase-FFCA28?logo=firebase&logoColor=black" alt="Firebase" />
  <img src="https://img.shields.io/badge/Backend-.NET%2010-512BD4?logo=dotnet&logoColor=white" alt=".NET 10" />
  <img src="https://img.shields.io/badge/DB-PostgreSQL-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL" />
  <img src="https://img.shields.io/badge/ORM-EF%20Core-512BD4" alt="EF Core" />
  <img src="https://img.shields.io/badge/Deploy-Render-46E3B7?logo=render&logoColor=black" alt="Render" />
  <img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT License" />
</p>

</div>

---

## İçindekiler

- [Proje Hakkında ve Rol Bazlı Deneyim](#proje-hakkında-ve-rol-bazlı-deneyim)
- [Özellikler](#özellikler)
- [Ekran Görüntüleri](#ekran-görüntüleri)
- [Sistem Mimarisi ve Proje Yapısı](#sistem-mimarisi-ve-proje-yapısı)
- [Çekirdek Servisler ve Çalışma Yöntemleri](#çekirdek-servisler-ve-çalışma-yöntemleri)
  - [Adaptif Arka Plan Konum Takip Motoru](#adaptif-arka-plan-konum-takip-motoru)
  - [Canlı Harita, SignalR ve Güvenli Bölge](#canlı-harita-signalr-ve-güvenli-bölge)
  - [Bildirim Orkestrasyonu ve Yerel İlaç Alarm Sistemi](#bildirim-orkestrasyonu-ve-yerel-ilaç-alarm-sistemi)
  - [Sesli ve Görsel Anı Sistemi, Medya İşleme ve Önbellekleme](#sesli-ve-görsel-anı-sistemi-medya-işleme-ve-önbellekleme)
  - [Ağ Güvenliği, İzin, Bağlantı ve Tema Katmanları](#ağ-güvenliği-izin-bağlantı-ve-tema-katmanları)
- [Backend (AlzCare API)](#backend-alzcare-api)
  - [Katmanlı Mimari (Clean Architecture)](#katmanlı-mimari-clean-architecture)
  - [Veri Modeli](#veri-modeli)
  - [Kimlik Doğrulama ve Yetkilendirme](#kimlik-doğrulama-ve-yetkilendirme)
  - [REST API Uç Noktaları](#rest-api-uç-noktaları)
  - [Gerçek Zamanlı İletişim (SignalR)](#gerçek-zamanlı-iletişim-signalr)
  - [Push Bildirimleri (FCM)](#push-bildirimleri-fcm)
  - [Arka Plan İşçileri](#arka-plan-işçileri)
  - [İlaç ve Konum Kuralları](#ilaç-ve-konum-kuralları)
  - [Yapılandırma (Ortam Değişkenleri)](#yapılandırma-ortam-değişkenleri)
  - [Dağıtım (Render)](#dağıtım-render)
- [Teknoloji Yığını ve Paketler](#teknoloji-yığını-ve-paketler)
- [Platform Yapılandırması ve İzinler](#platform-yapılandırması-ve-izinler)
- [Kurulum ve Çalıştırma Rehberi](#kurulum-ve-çalıştırma-rehberi)
- [Geliştirici / Ekip ve Lisans](#geliştirici--ekip-ve-lisans)

---

## Proje Hakkında ve Rol Bazlı Deneyim

**AlzCare**, Alzheimer ve demans hastalarının günlük yaşam güvenliğini artırırken bakım veren yakınlarının uzaktan takip, ilaç yönetimi, acil durum müdahalesi ve duygusal/bilişsel destek süreçlerini tek bir platformda birleştirir.

Bu depo iki parçadan oluşur:

| Klasör | İçerik |
|---|---|
| `mobile/` | **Flutter** istemci uygulaması (hasta ve bakım veren modları) |
| `Backend/` | **.NET 10 Web API** (PostgreSQL, EF Core, SignalR, Firebase, arka plan işçileri) |

Mobil uygulama backend ile REST API (Dio), SignalR (`/hubs/location`) ve Firebase Cloud Messaging (FCM) üzerinden haberleşir; medya dosyalarını Firebase Storage'a yükler.

### Rol Bazlı Deneyim Özeti

| Özellik / Yetki | Hasta (`patient`) | Ana Yönetici Takipçi (`primary admin`) | Bakım Ekibi Üyesi (`follower`) |
|---|---|---|---|
| **Arka plan GPS konum paylaşımı** | Evet (adaptif servis) | Hayır | Hayır |
| **Acil durum (SOS) çağrısı** | Evet (kaydırmalı buton) | Hayır | Hayır |
| **Canlı harita ve hasta takibi** | Hayır | Evet | Evet |
| **Güvenli bölge (geofence) ekleme/silme** | Hayır | Evet | Görüntüleme |
| **İlaç planlama ve düzenleme** | Hayır | Evet | Görüntüleme |
| **Günlük ilaç alım işaretleme** | Evet | Evet | Durum görüntüleme |
| **Anı akışı (fotoğraf / ses)** | Görüntüleme ve dinleme | Oluşturma / düzenleme / silme | Oluşturma (kendi içeriği) |
| **Bakım ağı yönetimi** | Davet kodu üretme | Üye çıkarma, yönetici devri, etiketleme | Görüntüleme / ayrılma |
| **Uyarı merkezi (bildirimler)** | İlaç hatırlatıcısı | Tüm uyarıları yönetme | Uyarıları görüntüleme |

### Erişilebilirlik İlkeleri (Hasta Modu)

- **Yüksek okunabilirlik ve kontrast:** Açık ve koyu temada `ThemeExtension<AppColors>` üzerinden yönetilen anlamsal renk token'ları.
- **Büyük dokunma hedefleri ve düşük bilişsel yük:** Sadeleştirilmiş 4 sekmeli navigasyon ve net durum rozetleri.
- **Yanlış tetikleme korumalı SOS:** Tek tık yerine kaydırmalı (`SlideToSosButton`) acil yardım mekanizması.
- **Tek tıkla iletişim:** Sevdiklerim kartları üzerinden doğrudan telefon araması (`tel:` şeması).

---

## Özellikler

### Hasta Modu

- **Erişilebilir Ana Ekran (`PatientDashboardScreen`):** Günlük ilaç ilerleme rozeti, bekleyen/tamamlanan ilaç kartları ve sevdiklerine hızlı erişim alanı.
- **Kaydırmalı Acil Durum (SOS) (`SlideToSosButton`):** Kaydırıldığında en fazla `5 saniye` bekleyerek yüksek doğrulukta GPS konumu almaya çalışır; zaman aşımında son bilinen konuma düşer. Hiç konum alınamasa bile `null` koordinatlarla acil durum uyarısı sunucuya anında gönderilir; **konum eksikliği yardım çağrısını asla engellemez.**
- **Sevdiklerim Hızlı Arama Izgarası:** Bakım ekibindeki yakınların fotoğraflı kartları üzerinden tek dokunuşla arama (`url_launcher` / `tel:`).
- **Hafıza ve Anı Akışı:** Aile bireylerinin paylaştığı fotoğraflı metin kartları ve sesli mesajları sadeleştirilmiş arayüzde görüntüleme ve dinleme.

### Bakım Veren Modu

- **Çoklu Hasta Destekli Kontrol Paneli:** `ActivePatientSwitcherChip` ile birden fazla hasta arasında anında geçiş, `SafetyStatusCard` ile anlık güvenlik durumu, `LatestAlertBanner` ile son uyarı özeti ve günlük ilaç özeti.
- **Canlı Harita ve Güvenli Bölge Yönetimi:** MapLibre vektör haritası üzerinde hasta konumlarının canlı takibi, güvenli bölge (geofence) ekleme/güncelleme/silme ve takipçinin kendi konum yön göstergesi.
- **İlaç Planlama ve Günlük Takip:** İlaç adı, dozaj seçici, haftalık gün seçimi, çoklu saat dilimi, başlangıç/bitiş tarihi ve kullanım talimatları tanımlama; tarih çubuğuyla günlük alım loglarını inceleme ve işaretleme.
- **Sesli ve Görsel Anı Oluşturma:** Mikrofonla ses kaydı alıp önizleyerek paylaşma; galeriden veya kameradan kırpılmış fotoğraf ve metin gönderisi oluşturma, düzenleme ve silme.
- **Bakım Ağı (`care_network`):** Davet kodu üretme ve katılma, üye yakınlık etiketini düzenleme, ana yönetici yetkisini devretme, üye çıkarma, ekipten ayrılma ve üye detay ekranı.
- **Uyarı Merkezi (`notifications`):** Güvenli bölge ihlali, konum kaybı, kaçırılan ilaç ve SOS uyarılarını listeleme; tekli/toplu okundu işaretleme, tekli/toplu silme ve uyarıya tıklayarak ilgili ekrana doğrudan geçiş.
- **Profil ve Görünüm:** Profil bilgisi güncelleme, dairesel avatar kırpma/yükleme/kaldırma ve Açık / Koyu / Sistem tema seçimi.

### İlk Kurulum ve Kimlik Doğrulama

- **Uygulama Tanıtım Slaytları (`AppOnboardingScreen`):** İlk açılışta gösterilen etkileşimli tanıtım deneyimi.
- **Rol Bazlı Kurulum (`PatientSetupScreen`, `CaregiverSetupScreen`):** Hasta için davet kodu üretme; bakım veren için davet koduyla eşleşme akışı.
- **Kimlik Doğrulama:** Rol seçimli kayıt, oturum geri yükleme ve 3 adımlı OTP doğrulamalı şifre sıfırlama (`ForgotPasswordBottomSheet`: e-posta → OTP kodu → yeni şifre).

---

## Ekran Görüntüleri

| Hasta Modu — Ana Ekran & SOS | Hasta Modu — İlaçlar | Hasta Modu — Anı Akışı |
| :---: | :---: | :---: |
| <img src="screenshots/patient_dashboard.png" alt="Hasta Modu — Ana Ekran ve SOS" width="240" /> | <img src="screenshots/patient_medicine_screen.png" alt="Hasta Modu — İlaçlar" width="240" /> | <img src="screenshots/patient_memories.png" alt="Hasta Modu — Anı Akışı" width="240" /> |

| Bakım Veren — Kontrol Paneli | Bakım Veren — Canlı Harita | Bakım Veren — Bakım Ağı |
| :---: | :---: | :---: |
| <img src="screenshots/caregiver_dashboard.png" alt="Bakım Veren — Kontrol Paneli" width="240" /> | <img src="screenshots/caregiver_map.png" alt="Bakım Veren — Canlı Harita" width="240" /> | <img src="screenshots/caregiver_network.png" alt="Bakım Veren — Bakım Ağı" width="240" /> |

---

## Sistem Mimarisi ve Proje Yapısı

Uygulama, **Feature-First Clean Architecture** yaklaşımıyla yapılandırılmıştır. Her özellik modülü kendi `data`, `domain` ve `presentation` katmanlarına ayrılır; ortak altyapı `lib/core/` altında tutulur.

- **Durum Yönetimi:** `flutter_bloc` (`BLoC` ve `Cubit`), `equatable`.
- **Fonksiyonel Hata Yönetimi:** `fpdart` (`Either<Failure, T>`) ile repository/usecase katmanında öngörülebilir hata akışı ve merkezi `ErrorHandler`.
- **Navigasyon:** `go_router` üzerinde `StatefulShellRoute.indexedStack` (Hasta: 4 sekme, Bakım Veren: 6 sekme), `GoRouterRefreshStream(AuthBloc)` ile reaktif oturum yönlendirmesi ve `AudioRouteObserver` ile sayfa geçişlerinde sesin otomatik duraklatılması.
- **Çift DI Container Mimarisi (`getIt` & `bgGetIt`):**
  - Ön plan UI isolate'ı için `injectable` + `get_it` (`getIt`).
  - Arka plan konum servisi isolate'ı (`location_bg_service.dart`) belleği ana uygulamayla paylaşmadığı için yalnızca `FlutterSecureStorage`, `Dio` + `AuthInterceptor`, konum repository/usecase, `Battery` ve `Connectivity` bağımlılıklarını kaydeden hafif ve yalıtılmış `bgGetIt`.

```mermaid
flowchart TD
  subgraph Presentation["Presentation Katmanı"]
    UI["Pages & Widgets"]
    BLOC["BLoC / Cubit"]
    ROUTER["GoRouter (StatefulShellRoute)"]
    OVERLAY["Connectivity & Permission Overlays"]
  end

  subgraph Domain["Domain Katmanı"]
    UC["UseCases"]
    ENT["Entities & Repository Interfaces"]
    EITHER["Either<Failure, T> (fpdart)"]
  end

  subgraph Data["Data & Altyapı Katmanı"]
    REPO["Repository Implementations"]
    DIO["DioClient + Interceptors"]
    HUB["LocationHubDataSource (SignalR)"]
    CACHE["Audio & Image Cache Managers"]
    NOTIF["NotificationService & Local Alarms"]
  end

  subgraph External["Dış ve Cihaz Servisleri"]
    REST["REST API"]
    SR["SignalR Hub (/hubs/location)"]
    FB["Firebase (FCM & Storage)"]
    DEV["GPS, Pil, Pusula, Mikrofon & Yerel Bildirimler"]
  end

  UI --> BLOC
  ROUTER --> UI
  OVERLAY --> UI
  BLOC --> UC
  UC --> ENT
  UC --> EITHER
  REPO --> ENT
  DIO --> REST
  HUB --> SR
  REPO --> DIO
  REPO --> HUB
  REPO --> CACHE
  NOTIF --> FB
  NOTIF --> DEV
  REPO --> FB
  REPO --> DEV
```

<details>
<summary><strong>Dizin Ağacı ve 13 Feature Modülü Sorumluluk Tablosu</strong></summary>

```text
lib/
├── core/
│   ├── cache/       # AppAudioCacheManager, AppImageCacheManager
│   ├── di/          # getIt (ön plan) & bgGetIt (arka plan), injectable config
│   ├── errors/      # ErrorHandler, Exceptions, Failures
│   ├── network/     # DioClient, ConnectivityService, Interceptors
│   ├── router/      # app_router.dart, AudioRouteObserver, GoRouterRefreshStream
│   ├── services/    # AppAudioPlayerService, AudioRecordService, MediaService, PermissionService
│   ├── theme/       # AppTheme, AppColors (ThemeExtension), ThemeCubit
│   ├── utils/       # SafeZoneCalculator, PhoneLauncher
│   └── widgets/     # Paylaşılan UI bileşenleri
├── features/
│   ├── auth/
│   ├── care_network/
│   ├── caregiver/
│   ├── connectivity_overlay/
│   ├── location_tracking/
│   ├── map_viewer/
│   ├── medication/
│   ├── memory_content/
│   ├── notifications/
│   ├── onboarding/
│   ├── patient/
│   ├── permission_overlay/
│   └── profile/
├── firebase_options.dart
└── main.dart
```

| Modül | Sorumluluk |
|---|---|
| `auth` | Giriş, rol seçimli kayıt, JWT oturum kontrolü, çıkış ve 3 adımlı OTP şifre sıfırlama |
| `onboarding` | Uygulama tanıtım slaytları, hasta/bakım veren ilk kurulum ve davet kodu eşleşmesi |
| `patient` | Hasta ana ekranı, günlük ilaç özeti, sevdiklerim hızlı arama ve kaydırmalı SOS |
| `caregiver` | Çoklu hasta geçişli bakım veren kontrol paneli, güvenlik durumu ve son uyarı bandı |
| `medication` | İlaç ekleme/güncelleme/silme, günlük alım logları ve tarih bazlı liste/detay |
| `location_tracking` | Hasta cihazında arka plan GPS servisi ve `AdaptiveLocationTrackerPolicy` karar motoru |
| `map_viewer` | MapLibre vektör harita, SignalR canlı takip, güvenli bölge yönetimi ve takipçi konumu |
| `memory_content` | Alt modüllerle (`feed`, `create_audio_post`, `create_text_post`) anı akışı ve içerik üretimi |
| `care_network` | Bakım ekibi listesi, davet kodu, yakınlık etiketi, yönetici devri ve üye yönetimi |
| `notifications` | FCM + yerel bildirim orkestrasyonu, 6 kanal yönetimi, uyarı merkezi ve ilaç alarmları |
| `profile` | Profil bilgisi düzenleme, avatar yönetimi ve tema modu seçimi |
| `permission_overlay` | Rol bazlı zorunlu izin kalkanı ve Android kesin alarm/pil muafiyeti yönetimi |
| `connectivity_overlay` | Gerçek internet erişimi doğrulaması ve çevrimdışı koruma ekranı |

</details>

---

## Çekirdek Servisler ve Çalışma Yöntemleri

### Adaptif Arka Plan Konum Takip Motoru

Konum toplama ve gönderme sorumluluğu kullanıcı rolüne göre kesin biçimde ayrılmıştır:

- **Hasta (`patient`):** Arka plan konum servisi (`LocationBgService`) `main.dart` içinde yalnızca yapılandırılır (`autoStart: false`). Gerçek başlatma; hasta oturumu, GPS'in açık olması ve **"Her Zaman" (Always)** konum izni doğrulandığında `PermissionOverlayRepositoryImpl` tarafından yapılır.
- **Bakım Veren (`caregiver`):** Arka plan konum gönderim servisi takipçi cihazında **asla çalıştırılmaz**; oturum veya izin kontrolü sırasında çalışıyorsa derhal durdurulur.
- **Oturum Güvenliği:** Arka plan isolate'i gönderim öncesi JWT hasta oturumunu `60 saniye` TTL ile önbellekli doğrular; token silinmişse veya `401` alınıp taze doğrulama başarısız olursa tüm abonelikleri iptal edip `stopSelf()` ile kendini kapatır.
- **Platform Mekanizması:**
  - **Android:** `FOREGROUND_SERVICE_LOCATION` + `WatchdogReceiver` + `autoStartOnBoot: true` + düşük öncelikli kalıcı bildirim kanalı (`location_channel`, ID: `888`).
  - **iOS:** Sürekli konum güncellemeleri (`allowBackgroundLocationUpdates: true`, `pauseLocationUpdatesAutomatically: false`) + periyodik `onIosBackground` Background Fetch (asgari `60 saniye` aralık).

`AdaptiveLocationTrackerPolicy` pil ömrünü korurken hareket kaçırmamak için 3 güç modu ve üzerine binen bir düşük pil profili kullanır:

```mermaid
stateDiagram-v2
  [*] --> active: "Servis başlatıldı"
  active --> stationary: "4 dk hareketsizlik"
  stationary --> deepStationary: "20 dk hareketsizlik"
  stationary --> active: "Gerçek hareket veya araç hızı (>= 3.5 m/s, >= 15 m)"
  deepStationary --> active: "Gerçek hareket veya araç hızı (>= 3.5 m/s, >= 15 m)"

  note right of active
    Pil <= %20 ve şarjda değilken
    Düşük Pil Profili tüm modların
    üzerine biner; şarja takılınca
    anında normal profile dönülür.
  end note
```

**5 Aşamalı Konum Değerlendirme Hattı (`evaluatePosition`):**

1. **İç Mekân GPS Kayması (Drift) Filtresi:** Hata yarıçapı `> 80 m` ise ve daha önce gönderilmiş bir konum varsa, yer değiştirme `max(accuracy × 1.2, 100 m)` eşiğini aşmadıkça örnek gürültü sayılarak reddedilir.
2. **Gerçek Hareket ve Araç Hızı Tespiti:** Asgari hareket mesafesi normal pilde `25 m`, düşük pilde `40 m`'dir. Sabit moddan uyanma eşiği `max(asgariHareket, 40 m, accuracy × 1.1)` olarak uygulanır. Hız `≥ 3.5 m/s` (~12.6 km/sa) ve yer değiştirme `≥ 15 m` ise anında `active` moda geçilir.
3. **Hata Sonrası Üstel Geri Çekilme (Exponential Backoff):** Ardışık gönderim hatalarında bekleme süresi `15 sn → 30 sn → 60 sn → 120 sn → 240 sn → en fazla 5 dk` olarak artar; bağlantı döndüğünde veya gönderim başarılı olduğunda sıfırlanır.
4. **Throttle ve Trailing-Edge Flush:** Normal pilde standart `25 sn` (hızlı hareket `15 sn`), düşük pilde standart `50 sn` (hızlı hareket `30 sn`) aralık sınırı uygulanır. Throttle'a takılan gerçek hareket kaybolmaz; kalan süre sonunda kuyruktan gönderilir.
5. **Eşzamanlılık, Çevrimdışı ve Bakım Kontrolleri:** `isSending` kilidiyle aynı anda iki istek atılmaz (`pendingPosition` kuyruğu). Her `2 dakikada bir` çalışan bakım zamanlayıcısı hareketsiz mod geçişini ve **heartbeat** gönderimini (normal `10 dk`, derin sabit `15 dk`, düşük pil `20 dk`) denetler. Şarj tak/çıkar olaylarında `30 sn` debounce uygulanır.

<details>
<summary><strong>Platform Bazlı GPS Akış Profilleri ve Parametre Referans Tablosu</strong></summary>

| Mod / Pil Durumu | Doğruluk | Android Mesafe / Aralık | iOS Mesafe / ActivityType |
|---|---|---|---|
| **Active (Normal Pil)** | `High` | `25 m` / `15 sn` | `25 m` / `otherNavigation` |
| **Active (Düşük Pil ≤ %20)** | `Medium` | `35 m` / `30 sn` | `35 m` / `other` |
| **Stationary (4+ dk sabit)** | `Medium` | `40 m` / `60 sn` | `50 m` / `other` |
| **Deep Stationary (20+ dk sabit)** | `Medium` | `50 m` / `60 sn` | `100 m` / `other` |

| Parametre | Değer | Açıklama |
|---|---|---|
| Bakım zamanlayıcısı | `2 dk` | Hareketsiz mod geçişi ve heartbeat kontrolü |
| Heartbeat (normal / derin sabit / düşük pil) | `10 dk` / `15 dk` / `20 dk` | Hareketsizken canlılık ve pil bildirimi |
| Stationary / DeepStationary geçişi | `4 dk` / `20 dk` | Son gerçek hareketten sonra güç düşürme |
| Düşük pil eşiği | `≤ %20` (şarjda değil) | Doğruluk, mesafe, throttle ve heartbeat profilini değiştirir |
| Standart throttle (normal / düşük pil) | `25 sn` / `50 sn` | Ardışık normal hareket gönderim sınırı |
| Hızlı hareket throttle (normal / düşük pil) | `15 sn` / `30 sn` | Araç hızı veya `≥ 100 m` sıçrama sınırı |
| İç mekân GPS drift eşiği | `> 80 m` | Hatalı iç mekân kaymalarını eler |
| Backoff aralığı | `15 sn → 5 dk` | Ardışık gönderim hatalarında üstel bekleme |
| Şarj değişimi debounce | `30 sn` | Kablo tak/çıkar titreşimlerini sönümler |
| iOS Background Fetch min aralığı | `60 sn` | Ardışık arka plan uyandırma sınırı |
| Arka plan JWT önbellek TTL | `60 sn` | Güvenli depoyu yormadan oturum doğrulama |
| SOS GPS zaman aşımı | `5 sn` (`High`) | Zaman aşımında son bilinen konum / `null` fallback |
| Takipçi harita GPS zaman aşımı / filtre | `3 sn` / `15 m` (`High`) | Yalnızca Harita sekmesinde kendi konumu için |

</details>

---

### Canlı Harita, SignalR ve Güvenli Bölge

- **MapLibre GL + OpenFreeMap Vektör Haritalar:** Raster PNG karolar yerine vektör tile stilleri kullanılır (`MapLibreStyleConfig`). Açık temada `bright` (`https://tiles.openfreemap.org/styles/bright`), koyu temada `fiord` (`https://tiles.openfreemap.org/styles/fiord`) stili yüklenir.
- **Gerçek Zamanlı Akış (`LocationHubDataSourceImpl`):** SignalR (`/hubs/location`) bağlantısı JWT `accessTokenFactory` ile kurulur; `SubscribeToPatientTracking` ile hastalar abone olunur ve `ReceiveLocationUpdate` ile `SafeZonesUpdated` olayları yayın akışlarına aktarılır. `.withAutomaticReconnect()` sonrasında `_resubscribe` otomatik çalışır ve `_connectionGeneration` nesil sayacı eski asenkron bağlantıların yarış durumuna girmesini engeller.
- **Kaynak Tasarrufu Politikası:**
  - Takipçinin kendi GPS akışı (3 aşamalı: `getLastKnownPosition` → `3 sn` timeout `getCurrentPosition` → `15 m` `getPositionStream`) yalnızca **Harita sekmesi (index 2)** açıkken ve uygulama ön plandayken çalışır.
  - SignalR canlı bağlantısı yalnızca **Dashboard (sekme 0)** ve **Harita (sekme 2)** sekmelerinde aktif tutulur.
- **Web Mercator `SafeZoneCalculator`:** MapLibre'nin `512 px` vektör tile projeksiyonunda enleme bağlı (`cos(lat)`) sabit ekran piksel çemberi ile gerçek dünya metre yarıçapı ve ters zoom (`2.0..19.0`) dönüşümü yapar.
- **Harita Detayları:** `flutter_compass` ile takipçi yön konisi, genişleyebilir hasta marker'ları ve deterministik marker z-order sıralaması (`patient_marker_z_order.dart`).

---

### Bildirim Orkestrasyonu ve Yerel İlaç Alarm Sistemi

`NotificationService` hem uzak **Firebase Cloud Messaging (FCM)** mesajlarını hem de cihaz içi zamanlanmış ilaç alarmlarını tek merkezde orkestre eder:

```mermaid
flowchart LR
  FCM_FG["FCM Ön Plan (onMessage)"] --> NS["NotificationService"]
  FCM_BG["FCM Arka Plan / Kapalı"] --> BG_FLAG["NetworkSyncFlagStorage (NETWORK_UPDATED)"]
  FCM_BG --> OS_BANNER["OS Bildirim Banner'ı"]
  OS_BANNER --> NS
  LOCAL["Yerel İlaç Alarmları (zonedSchedule)"] --> NS

  NS --> FILTER["Oturum & Rol Filtresi + 1500 ms Dedup"]
  FILTER --> READ["Uyarıyı Okundu İşaretle"]
  FILTER --> ROUTE["go_router Rol Bazlı Deep-Link"]
```

- **6 Özel Android Bildirim Kanalı ve iOS `InterruptionLevel`:**
  - `emergency_sos_channel` (`max`, `alarm` kategorisi, özel üçlü titreşim `[0, 500, 250, 500, 250, 500]`, iOS `timeSensitive`)
  - `safezone_alerts_channel` (`max`, iOS `timeSensitive`)
  - `medication_reminders_channel` (`max`, `alarm` kategorisi + `fullScreenIntent`, iOS `timeSensitive`)
  - `care_team_channel` (`high`, iOS `active`)
  - `status_updates_channel` (`default`, iOS `active`)
  - `alzcare_high_priority_channel` (`max`, iOS `active`)
- **Diff Bazlı Yerel İlaç Alarmları (`calculateMedicationAlarms`):**
  - `Europe/Istanbul` saat diliminde tek seferlik (`none`), günlük (`daily`) veya haftalık (`weekly`) alarm hesaplanır.
  - **FNV-1a** hash algoritmasıyla deterministik 31-bit pozitif alarm ID'leri üretilir; senkronizasyon yalnızca içeriği değişen veya silinen alarmlara dokunur.
  - Android Doze ve üretici (OEM) kısıtlamalarına karşı 3 kademeli planlama fallback'i kullanılır: `alarmClock` → `exactAllowWhileIdle` → `inexactAllowWhileIdle`.
- **Çift Bildirim Önleme ve Sessiz Eşitleme:** Arka plandaki FCM mesajlarında OS zaten banner gösterdiği için yeniden yerel bildirim üretilmez; `NETWORK_UPDATED` olayında yalnızca ön plan isolate'ının okuyacağı yenileme bayrağı `NetworkSyncFlagStorage` ile diske yazılır.

---

### Sesli ve Görsel Anı Sistemi, Medya İşleme ve Önbellekleme

- **Merkezi Tek Oynatıcı (`AppAudioPlayerService`):** Uygulama genelinde tek bir `just_audio` `AudioPlayer` örneği yönetilir:
  - Aynı anda iki sesin çakışması mimari olarak engellenir.
  - `trackListenable` ile `positionListenable` (`~60 FPS` / `16 ms`) ayrı tutulur; oynatma sırasında yalnızca aktif kart yeniden çizilir.
  - `50` kayıtlık LRU yarım kalan pozisyon hafızası ve duraklatma-devam frame kayması koruması (`_positionFloorOnResume`).
  - `AudioSession` (telefon araması / kulaklık çıkması kesintileri), `WidgetsBindingObserver` (arka plana geçiş) ve `AudioRouteObserver` (sayfa geçişi) ile otomatik duraklatma.
- **Ses Kaydı (`AudioRecordService`):** `record` paketiyle `AAC-LC`, `128 kbps`, `44.1 kHz` `.m4a` formatında kayıt alır; kayıt başlamadan önce aktif oynatmayı durdurur ve iptalde geçici dosyaları temizler.
- **Görsel İşleme (`MediaService`) ve Firebase Storage:** `image_picker` + `image_cropper` aktif temaya uyumlu UI sunar (`avatar`: `600×600` 1:1 dairesel kırpma; `memoryPhoto`: max `1600 px` JPEG). Medya dosyaları `FirebaseStorageRepositoryImpl` ile `cacheControl: public, max-age=31536000` metadata'sıyla yüklenir ve silinir.
- **Disk ve Bellek Önbellekleri:**
  - `AppAudioCacheManager`: `7 gün` / `50` ses dosyası disk önbelleği + `SharedPreferences` üzerinde `200` LRU kalıcı süre önbelleği.
  - `AppImageCacheManager`: `7 gün` / `50` görsel disk önbelleği + profil fotoğrafı URL değişiminde eski görselin bellek/diskten otomatik tahliyesi.

---

### Ağ Güvenliği, İzin, Bağlantı ve Tema Katmanları

- **JWT ve `AuthInterceptor`:** Erişim token'ı `FlutterSecureStorage` üzerinde şifreli saklanır. Eşzamanlı `401` yanıtlarında `_refreshTokenFuture` kilidiyle tek bir token yenileme isteği gönderilir; yenileme isteğinin kendisi `401`/`403` alırsa döngü kırılır ve oturum temizlenir. Hem `getIt` hem `bgGetIt` isolate'larıyla uyumlu çalışır.
- **İzin Koruma Katmanı (`PermissionOverlayHost`):**
  - **Hasta:** GPS servisi + Ön plan konum + "Her Zaman" arka plan konum + Bildirim + Android kesin alarm (`SCHEDULE_EXACT_ALARM`) + Pil optimizasyonu muafiyeti (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`).
  - **Bakım Veren:** Bildirim izni.
  - İzinler tamamlandığında hasta cihazında arka plan konum servisi otomatik başlatılır ve FCM token backend ile senkronize edilir.
- **Bağlantı Koruma Katmanı (`ConnectivityOverlayHost` & `ConnectivityService`):** `connectivity_plus` ve `internet_connection_checker_plus` ile gerçek internet erişimi doğrulanır. Dio bağlantı hatalarında `ConnectivityInterceptor` anlık kontrol tetikler; uygulama arka plana geçince dinleyiciler duraklatılır.
- **Çift Tema (`ThemeCubit` & `AppColors`):** Açık / Koyu / Sistem teması `SharedPreferences` üzerinde kalıcı tutulur; `SystemUiMode.edgeToEdge` ile sistem çubukları aktif tema parlaklığıyla uyumlu güncellenir.

---

## Backend (AlzCare API)

Mobil uygulamanın konuştuğu sunucu `Backend/` klasöründedir: **.NET 10 Web API**, **PostgreSQL** üzerinde **Entity Framework Core**, gerçek zamanlı konum için **SignalR**, push bildirimleri ve dosya depolama için **Firebase Admin SDK**, e-posta için **Brevo**. Render üzerinde Docker konteyneri olarak çalışır.

### Katmanlı Mimari (Clean Architecture)

| Katman | Proje | Sorumluluk |
|---|---|---|
| **Domain** | `AlzheimerApp.Domain` | Saf C# entity'leri ve enum'lar (`UserRole`, `MedicineStatus`, `SafeZoneStatus`, `AlertType` …). Hiçbir dış kütüphaneye bağımlı değildir. |
| **Application** | `AlzheimerApp.Application` | İş kuralları (servisler), DTO'lar, repository/servis arayüzleri, yetki politikası (`PatientPermissions`), zamanlama ve güvenli bölge hesapları (`ScheduleCalendar`, `SafeZoneGeometry`). |
| **Infrastructure** | `AlzheimerApp.Infrastructure` | `ApplicationDbContext`, EF Core migration'ları, repository'ler ve dış servis implementasyonları (`FirebaseNotificationService`, `FirebaseStorageService`, `BrevoEmailService`). |
| **API** | `AlzheimerApp.API` | Controller'lar (iş mantığı içermez), `LocationHub` (SignalR), arka plan işçileri (`BackgroundJobs`) ve `Program.cs` yapılandırması. |

```mermaid
flowchart LR
  APP["Flutter Uygulaması"] -->|"REST + JWT"| API["API Katmanı<br/>Controllers"]
  APP <-->|"WebSocket + JWT"| HUB["LocationHub<br/>/hubs/location"]
  API --> SVC["Application<br/>Servisler & Kurallar"]
  HUB --> SVC
  JOBS["BackgroundJobs<br/>4 işçi"] --> SVC
  SVC --> REPO["Infrastructure<br/>Repository'ler"]
  REPO --> DB[("PostgreSQL")]
  SVC --> FCM["Firebase Cloud Messaging"]
  SVC --> STO["Firebase Storage"]
  SVC --> MAIL["Brevo E-posta API"]
  FCM -->|"Push"| APP
```

### Veri Modeli

```mermaid
erDiagram
  User ||--o{ PatientFollower : "hasta olarak"
  User ||--o{ PatientFollower : "takipçi olarak"
  User ||--o{ PatientInvite : "davet kodları"
  User ||--o{ LocationLog : "konumlar"
  User ||--o{ SafeZone : "güvenli alanlar"
  User ||--o{ Medicine : "ilaçlar"
  Medicine ||--o{ MedicineLog : "günlük dozlar"
  User ||--o{ MemoryContent : "anılar"
  User ||--o{ AlertHistory : "uyarılar"
  AlertHistory ||--o{ AlertRead : "kişiye özel okundu/silindi"
```

| Tablo | İçerik |
|---|---|
| `Users` | Hesap (rol, e-posta, BCrypt şifre hash'i, telefon, profil fotoğrafı, `FcmToken`, şifre sıfırlama kodu hash'i) |
| `PatientFollowers` | Hasta ↔ takipçi bağı, yakınlık (`Kızı`, `Oğlu` …) ve `IsPrimary` (ekip yöneticisi) |
| `PatientInvites` | Davet kodları (yönetici daveti / üye daveti, son kullanma) |
| `LocationLogs` | Konum, doğruluk, pil, şarj, `ZoneStatus` (0/1/2), bildirim gönderildi bayrağı |
| `SafeZones` | Merkez + yarıçap (metre), aktif/pasif |
| `Medicines` | İlaç kuralı: saatler (`interval[]`), saate göre doz (`text[]`), günler, tarih aralığı |
| `MedicineLogs` | Tek doz: planlanan an (UTC), durum, alınma zamanı, o anki doz, hatırlatma gönderildi bayrağı |
| `MemoryContents` | Fotoğraf / ses / kimlik kartı anıları (yükleyen, kişi adı, yakınlık) |
| `AlertHistories` + `AlertReads` | Bildirim merkezi; okundu ve silindi bilgisi **kullanıcı başına** tutulur |

### Kimlik Doğrulama ve Yetkilendirme

- **JWT (7 gün geçerli):** Kullanıcı kimliği her zaman token'daki `NameIdentifier` claim'inden okunur; istemciden `userId` alınmaz.
- **Roller (`UserRole`):** `0` Patient, `1` Follower (bakım veren), `2` Admin (sistem yöneticisi). Kayıtta yalnızca `0` ve `1` seçilebilir.
- **Hasta bazlı yetki:** JWT rolü sadece hangi uygulama akışının açılacağını belirler. Bir hasta üzerinde neyin yapılabileceği `PatientPermissions` ile hesaplanır ve hem API tarafından uygulanır (yetkisiz istek `403 { error }`) hem de `my-patients` / dashboard cevabında `permissions` objesi olarak uygulamaya gönderilir:

| Yetki | Hasta | Ekip yöneticisi (primary) | Diğer takipçiler |
|---|---|---|---|
| Görme (`canView`) | ✅ | ✅ | ✅ |
| Doz işaretleme (`canMarkDoses`) | ✅ | ✅ | ✅ |
| İlaç yönetimi (`canManageMedicines`) | ❌ | ✅ | ❌ |
| Güvenli alan yönetimi (`canManageSafeZones`) | ❌ | ✅ | ❌ |
| Anı ekleme, kendi anısını düzenleme (`canAddMemories`) | ❌ | ✅ | ✅ |
| Tüm anıları düzenleme (`canManageAllMemories`) | ❌ | ✅ | ❌ |
| Ekip yönetimi (`canManageCareTeam`) | ❌ | ✅ | ❌ |

- **SignalR kimlik doğrulama:** WebSocket istemcileri header gönderemediği için token `?access_token=` ile yalnızca `/hubs` yollarında kabul edilir. `SubscribeToPatientTracking` sadece hastanın kendisine, ekibine ve sistem yöneticisine izin verir.
- **Şifremi unuttum:** E-postaya 6 haneli kod gider (15 dk geçerli, 60 sn tekrar gönderim beklemesi, 5 yanlış denemede iptal, veritabanında sadece hash'i tutulur). Kayıtlı olmayan e-postalara da aynı cevap döner.

### REST API Uç Noktaları

Tüm uç noktalar `/api` altındadır; `register`, `login` ve şifre sıfırlama dışındakiler `Authorization: Bearer <token>` ister. Swagger arayüzü `/swagger` adresindedir.

<details>
<summary><strong>Tüm uç noktalar</strong></summary>

| Modül | Metot & Yol | Açıklama |
|---|---|---|
| **Auth** | `POST /Auth/register` | Kayıt (rol `0` veya `1`, opsiyonel profil fotoğrafı URL'i) |
| | `POST /Auth/login` | Giriş → `token` + `user` |
| | `POST /Auth/refresh-my-token` | Güncel kullanıcı bilgisiyle yeni JWT |
| | `POST /Auth/forgot-password` | E-postaya 6 haneli kod gönderir |
| | `POST /Auth/verify-reset-code` | Kodu kullanmadan doğrular |
| | `POST /Auth/reset-password` | Kod + yeni şifre |
| **Users** | `PUT /Users/me` | Profil güncelleme (ad, telefon, e-posta, şifre) |
| | `POST /Users/me/photo` | Profil fotoğrafı yükleme (jpg/png/webp, dosya imzası kontrol edilir) → Firebase Storage |
| | `PUT /Users/fcm-token` | Cihazın FCM token'ını kaydeder |
| **Patient** | `GET /Patient/dashboard` | Hasta ana ekranı: bugünün dozları, yakınlar |
| **Follower** | `GET /Follower/my-patients` | Takip edilen hastalar + her biri için `permissions` |
| | `GET /Follower/patient/{id}/dashboard` | Bakım veren paneli: son konum, `zoneStatus`, ilaç özeti, son uyarı, okunmamış sayısı |
| | `POST /Follower/invite/generate` · `POST /Follower/invite/accept` | Davet kodu üretme / kodla ekibe katılma |
| | `GET /Follower/patient/{id}/has-admin` | Hastanın ekip yöneticisi var mı |
| | `GET /Follower/patient/{id}/team` | Bakım ekibi listesi |
| | `PUT /Follower/patient/{id}/members/{followerId}/relationship` | Yakınlık etiketini düzeltme |
| | `PUT /Follower/patient/{id}/transfer-admin/{newAdminId}` | Yöneticilik devri |
| | `DELETE /Follower/patient/{id}/remove/{followerId}` · `DELETE /Follower/patient/{id}/leave` | Üye çıkarma / ekipten ayrılma |
| | `POST /Follower/link` | Elle bağlama (yalnızca sistem yöneticisi) |
| **Location** | `POST /Location/log` | Hasta cihazından konum + pil (yalnızca hasta) |
| | `GET /Location/patients/latest` | Tüm hastaların son konumu, `zoneStatus`, telefon ve aktif güvenli alanları (tek istek) |
| | `GET /Location/patient/{id}/latest` · `GET /Location/patient/{id}/history` | Tek hastanın son konumu / konum geçmişi |
| **SafeZone** | `GET /SafeZone/patient/{id}` | Güvenli alanlar (`?includeInactive=true` ile durdurulanlar da) |
| | `POST /SafeZone` · `PUT /SafeZone/{id}` · `DELETE /SafeZone/{id}` | Ekleme / güncelleme / silme (yönetici) |
| **Medicine** | `POST /Medicine` · `PUT /Medicine/{id}` · `DELETE /Medicine/{id}` | İlaç yönetimi (yönetici); saat başına doz için `schedules` |
| | `GET /Medicine/patient/{id}` · `GET /Medicine/{id}` | İlaç listesi / tek ilaç |
| **MedicineLogs** | `GET /MedicineLogs/patient/{id}/date/{yyyy-MM-dd}` | O günün dozları (Türkiye takvim günü) |
| | `PUT /MedicineLogs/{id}/status` | Dozu alındı (`1`) / geri al (`0`) |
| **MemoryContent** | `POST /MemoryContent` · `PUT /MemoryContent/{id}` · `DELETE /MemoryContent/{id}` | Anı ekleme / kısmi güncelleme / silme |
| | `GET /MemoryContent/patient/{id}` · `GET /MemoryContent/patient/{id}/profiles` | Anılar (filtreli) / kişi bazlı sayfalı kartlar |
| **Alerts** | `GET /Alerts/patient/{id}` | Bildirim merkezi (okundu bilgisi kişiye özel) |
| | `PUT /Alerts/{id}/read` · `PUT /Alerts/patient/{id}/read-all` | Okundu işaretleme |
| | `DELETE /Alerts/{id}` · `DELETE /Alerts/patient/{id}` | Kişinin kendi listesinden silme |
| | `POST /Alerts/emergency` | SOS (yalnızca hasta; 60 sn içinde tekrar basılırsa ikinci push gitmez) |
| **Sistem** | `GET /health` | Durum, işlem başlangıç zamanı ve her arka plan işçisinin son çalışması |

</details>

### Gerçek Zamanlı İletişim (SignalR)

`/hubs/location` hub'ı her hasta için bir grup tutar. İstemci `SubscribeToPatientTracking(patientId)` ile abone olur ve şu olayları alır:

| Olay | Ne zaman | İçerik |
|---|---|---|
| `ReceiveLocationUpdate` | Hasta konum gönderdiğinde | `{ patientId, latitude, longitude, recordedAt, zoneStatus, batteryLevel, isCharging }` |
| `SafeZonesUpdated` | Güvenli alan eklenip, düzenlenip ya da silindiğinde | `{ patientId, safeZones: [...] }`: hastanın tüm aktif alanları; istemci listeyi olduğu gibi değiştirir |

### Push Bildirimleri (FCM)

Uygulama `data["type"]` alanına göre karar verir. `NETWORK_UPDATED` dışındakiler başlık ve metinle görünür; `NETWORK_UPDATED` sessizdir (sadece veri).

| `type` | Kime | Ne zaman |
|---|---|---|
| `SAFEZONE_EXIT` | Bakım ekibi | Güvenli alandan çıkış + dışarıda kaldıkça 15, 30, 45 ve 60. dakikalarda hatırlatma (`isReminder: "true"`) |
| `SAFEZONE_RETURN` | Bakım ekibi | Çıkıştan sonra güvenli alana dönüş |
| `LOCATION_LOST` / `LOCATION_RESTORED` | Bakım ekibi | 1 saattir konum gelmiyor / konum tekrar geliyor |
| `EMERGENCY_SOS` | Bakım ekibi | Hasta SOS gönderdi (konumla birlikte) |
| `MEDICATION_REMINDER` | Hasta | Doz saatinden 15 dk sonra hâlâ alınmadıysa |
| `MEDICATION_MISSED` | Bakım ekibi | Doz saatinden 60 dk sonra alınmadıysa (doz `Missed` olur) |
| `ROLE_UPDATED` | Yeni yönetici | Yöneticilik devredildi |
| `CARE_TEAM_JOINED` / `CARE_TEAM_REMOVED` | Yönetici / çıkarılan üye | Ekibe katılım / ekipten çıkarılma |
| `NETWORK_UPDATED` (sessiz) | Hasta + ekip (değişikliği yapan hariç) | Ekipte herhangi bir değişiklik; istemci ekranlarını yeniler |

Bildirim merkezine kaydedilen uyarı tipleri (`alertType`): `0` güvenli alan ihlali, `2` kaçırılan ilaç, `3` SOS, `5` konum alınamıyor. Ayrıntılı payload'lar `FCM_BILDIRIMLERI.md` dosyasındadır.

### Arka Plan İşçileri

| İşçi | Sıklık | Görev |
|---|---|---|
| `MedicineDailyGeneratorWorker` | Açılışta + her gün 00:01 (Türkiye) | Aktif ilaçlar için günün bekleyen dozlarını oluşturur |
| `MedicineAlarmWorker` | 1 dakikada bir | Saatinden 15 dk sonra hâlâ alınmayan dozlar için hastaya `MEDICATION_REMINDER` |
| `MedicineStatusSweeperWorker` | 5 dakikada bir | 60 dk geçen dozları `Missed` yapar, ekibe `MEDICATION_MISSED` |
| `LocationWatchdogWorker` | 5 dakikada bir | 1 saattir konum göndermeyen hastalar için `LOCATION_LOST` (sessizlik başına bir kez) |

Her işçi son çalışmasını `WorkerHeartbeat`'e yazar ve `GET /health` bunu gösterir. Sunucu uzun süre uykuda kaldıysa eski olaylar için bildirim gönderilmez (30 dakikalık bildirim penceresi); kayıtlar sessizce güncellenir.

### İlaç ve Konum Kuralları

- **Saat dilimi:** İlaç saatleri Türkiye yerel saatidir (`Europe/Istanbul`); dozların `scheduledAt` alanı UTC'dir. Günlük liste Türkiye takvim gününe göre çalışır.
- **Bir ilaç = bir kayıt:** Günde birden fazla saat `scheduleTimes` (veya saat başına doz için `schedules`) ile tek kayıtta tutulur. Her doz kaydı oluştuğu andaki dozu saklar, böylece doz sonradan değişse de geçmiş bozulmaz.
- **Doz durumları:** `0` bekliyor, `1` alındı, `2` kaçırıldı, `3` gecikti (saati geçti, 60 dk dolmadı; veritabanında tutulmaz, sadece API cevabında döner). Geçmiş günler için hiçbir zaman sonradan doz üretilmez.
- **Güvenli bölge durumu (`zoneStatus`):** `0` tanımlı alan yok, `1` içeride, `2` dışarıda. Dashboard ve harita durumu son konuma göre **o anki** alanlarla hesaplar. Konumun doğruluk payı (en fazla 50 m) sınırdaki hastanın lehine sayılır.

### Yapılandırma (Ortam Değişkenleri)

`appsettings.json` repoda yoktur (`.gitignore`). Canlı ortamda ayarlar çift alt çizgili ortam değişkenleriyle verilir:

| Değişken | Açıklama |
|---|---|
| `ConnectionStrings__DefaultConnection` | PostgreSQL bağlantısı. Render'ın verdiği `postgres://user:pass@host:port/db` biçimi `Program.cs` içinde Npgsql biçimine çevrilir. |
| `JwtSettings__Secret` · `JwtSettings__Issuer` · `JwtSettings__Audience` | JWT imzalama ayarları |
| `FirebaseSettings__Type` · `__ProjectId` · `__PrivateKeyId` · `__PrivateKey` · `__ClientEmail` · `__ClientId` | Firebase servis hesabı (FCM). `PrivateKey` içindeki `\n` karakterleri `Program.cs`'te gerçek satır sonuna çevrilir. |
| `FirebaseSettings__StorageBucket` | Profil fotoğraflarının yükleneceği Storage bucket'ı |
| `BrevoSettings__ApiKey` · `BrevoSettings__SenderEmail` · `BrevoSettings__SenderName` | Şifre sıfırlama e-postaları (Brevo'da doğrulanmış gönderici) |
| `MedicineSettings__TimeZone` · `__ReminderDelayMinutes` · `__MissedAfterMinutes` · `__NotificationWindowMinutes` | Opsiyonel; varsayılanlar `Europe/Istanbul`, `15`, `60`, `30` |

### Dağıtım (Render)

- `Backend/Dockerfile` ile çok aşamalı derleme yapılır; konteyner `8080` portunu dinler.
- **Otomatik migration:** Uygulama açılırken `MigrateAsync()` çalışır, yeni migration'lar veritabanına kendiliğinden uygulanır. Deploy sonrası Render log'larında `An error occurred while migrating` satırı olmamalıdır.
- **E-posta:** Render'ın ücretsiz planı SMTP portlarını (25, 465, 587) engellediği için e-postalar Brevo'nun HTTPS API'siyle gönderilir.
- **Uyku:** Ücretsiz planda servis 15 dakika istek almazsa uyur ve arka plan işçileri de durur. Bunu önlemek için cron-job.org gibi bir servisle 10 dakikada bir `GET /health` çağrılması önerilir.

---

## Teknoloji Yığını ve Paketler

| Katman | Teknoloji |
|---|---|
| **Framework & Dil** | Flutter, Dart `^3.11.4` |
| **Durum Yönetimi** | `flutter_bloc`, `equatable` |
| **Navigasyon** | `go_router` |
| **Dependency Injection** | `get_it`, `injectable` |
| **Ağ & Gerçek Zamanlı** | `dio`, `signalr_netcore`, `connectivity_plus`, `internet_connection_checker_plus` |
| **Harita & Konum** | `maplibre` + `OpenFreeMap`, `geolocator`, `latlong2`, `flutter_compass`, `flutter_background_service` |
| **Bildirim & Zamanlama** | `firebase_core`, `firebase_messaging`, `flutter_local_notifications`, `timezone` |
| **Medya & Depolama** | `firebase_storage`, `record`, `just_audio`, `audio_session`, `image_picker`, `image_cropper`, `cached_network_image`, `flutter_cache_manager` |
| **Güvenlik & Yerel Veri** | `flutter_secure_storage`, `jwt_decoder`, `shared_preferences`, `flutter_dotenv` |
| **Kod Üretimi & Yardımcılar** | `fpdart`, `json_annotation`, `json_serializable`, `injectable_generator`, `build_runner`, `intl`, `battery_plus`, `permission_handler`, `app_settings`, `url_launcher` |
| **Backend Framework** | .NET 10 Web API (ASP.NET Core), Clean Architecture |
| **Backend Veri** | PostgreSQL, Entity Framework Core 10 + `Npgsql.EntityFrameworkCore.PostgreSQL` (code-first, otomatik migration) |
| **Backend Gerçek Zamanlı & Bildirim** | SignalR, `FirebaseAdmin` (FCM), `Google.Cloud.Storage.V1` (Firebase Storage), Brevo e-posta API |
| **Backend Güvenlik & Doğrulama** | JWT Bearer (`Microsoft.AspNetCore.Authentication.JwtBearer`), `BCrypt.Net-Next`, `FluentValidation` |
| **Backend Dokümantasyon & Dağıtım** | Swagger (`Swashbuckle.AspNetCore`), Docker, Render |

<details>
<summary><strong>Kullanılan Paketler ve Görevleri (<code>pubspec.yaml</code> Özeti)</strong></summary>

| Kategori | Paket | Görevi |
|---|---|---|
| Mimari & DI | `flutter_bloc`, `equatable`, `fpdart`, `get_it`, `injectable` | BLoC/Cubit, değer eşitliği, `Either` hata modeli ve DI |
| Navigasyon | `go_router` | Rol bazlı deklaratif yönlendirme ve `StatefulShellRoute` |
| Ağ | `dio`, `signalr_netcore`, `connectivity_plus`, `internet_connection_checker_plus` | REST istekleri, canlı konum hub'ı ve gerçek internet kontrolü |
| Güvenlik & Konfig | `flutter_secure_storage`, `jwt_decoder`, `flutter_dotenv`, `shared_preferences` | JWT saklama/çözme, `.env` okuma ve yerel tercihler |
| Harita & Konum | `maplibre`, `latlong2`, `geolocator`, `flutter_compass`, `flutter_background_service`, `battery_plus` | Vektör harita, GPS, yön, arka plan servisi ve pil profili |
| Bildirim | `firebase_core`, `firebase_messaging`, `flutter_local_notifications`, `timezone` | FCM push ve diff bazlı zamanlanmış yerel ilaç alarmları |
| Medya & Önbellek | `firebase_storage`, `record`, `just_audio`, `audio_session`, `image_picker`, `image_cropper`, `path_provider`, `cached_network_image`, `flutter_cache_manager` | Ses kaydı/oynatma, görsel kırpma, bulut depolama ve disk önbelleği |
| İzin & Sistem | `permission_handler`, `app_settings`, `url_launcher`, `intl` | İzin yönetimi, ayar yönlendirme, telefon arama ve yerelleştirme |
| Kod Üretimi & Varlık | `build_runner`, `injectable_generator`, `json_serializable`, `json_annotation`, `flutter_launcher_icons`, `flutter_native_splash` | DI/JSON kod üretimi, uygulama ikonu ve açılış ekranı |

</details>

---

## Platform Yapılandırması ve İzinler

| Özellik | Android | iOS |
|---|---|---|
| **Minimum / Derleme Hedefi** | `minSdk 24` / `compileSdk 37` / Java 17 | `iOS 15.0+` |
| **Ek Derleme Ayarı** | `coreLibraryDesugaring` (`desugar_jdk_libs`) | CocoaPods (`use_frameworks!` / standart Podfile) |
| **Arka Plan Mekanizması** | `BackgroundService` (`foregroundServiceType="location"`), `WatchdogReceiver`, `ScheduledNotificationBootReceiver` | `UIBackgroundModes`: `location`, `fetch`, `processing`, `remote-notification`; `BGTaskScheduler`: `dev.flutter.background.refresh` |
| **Öne Çıkan İzinler** | `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE_LOCATION`, `WAKE_LOCK`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `RECORD_AUDIO`, `CAMERA`, `READ_MEDIA_IMAGES` | `NSLocationAlwaysAndWhenInUseUsageDescription`, `NSLocationAlwaysUsageDescription`, `NSLocationWhenInUseUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription` |
| **Harici URL Şemaları** | `tel`, `https`, `geo` | `tel`, `maps` |

---

## Kurulum ve Çalıştırma Rehberi

### A) Backend

**Ön koşullar:** .NET 10 SDK, PostgreSQL (yerel veya Render), `dotnet-ef` aracı (`dotnet tool install --global dotnet-ef`), bir Firebase servis hesabı ve (şifre sıfırlama için) bir Brevo hesabı.

1. `Backend/AlzheimerApp.API/appsettings.Development.json` dosyasını oluşturun (repoya göndermeyin):

```json
{
  "ConnectionStrings": { "DefaultConnection": "Host=localhost;Port=5432;Database=alzcare;Username=postgres;Password=postgres" },
  "JwtSettings": { "Secret": "<en az 32 karakter>", "Issuer": "AlzCare", "Audience": "AlzCareApp" },
  "FirebaseSettings": {
    "Type": "service_account",
    "ProjectId": "<proje-id>",
    "PrivateKeyId": "<...>",
    "PrivateKey": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n",
    "ClientEmail": "<...>",
    "ClientId": "<...>",
    "StorageBucket": "<proje-id>.firebasestorage.app"
  },
  "BrevoSettings": { "ApiKey": "<...>", "SenderEmail": "<doğrulanmış gönderici>", "SenderName": "AlzCare" }
}
```

2. Çalıştırın. Açılışta migration'lar veritabanına kendiliğinden uygulanır:

```bash
cd Backend
dotnet run --project AlzheimerApp.API
```

3. Swagger: `http://localhost:<port>/swagger`, durum: `http://localhost:<port>/health`.

Şema değişikliğinde yeni migration üretin; bir sonraki açılışta otomatik uygulanır:

```bash
dotnet ef migrations add <MigrationAdi> -p AlzheimerApp.Infrastructure -s AlzheimerApp.API
```

**Render'a dağıtım:** `Backend/Dockerfile` ile bir Web Service oluşturun ve [Yapılandırma](#yapılandırma-ortam-değişkenleri) tablosundaki ortam değişkenlerini girin. `ConnectionStrings__DefaultConnection` için Render PostgreSQL'in verdiği `postgres://kullanici:sifre@host:5432/db` biçimindeki adres kullanılabilir; `Program.cs` onu Npgsql biçimine çevirir (adreste port yoksa `:5432` ekleyin).

### B) Mobil Uygulama

Aşağıdaki komutlar `mobile/` klasöründe çalıştırılır.

#### Ön Koşullar

- **Flutter SDK** ve **Dart SDK** (`^3.11.4`)
- **Android Studio** + Android SDK + **JDK 17** (Android derlemesi için)
- **Xcode** + **CocoaPods** (iOS derlemesi için, macOS gerekir)
- **FlutterFire CLI** (kendi Firebase projenizi bağlamak için)

#### Adım 1 — Bağımlılıkları Yükleyin

```bash
flutter pub get
```

iOS için Pod bağımlılıklarını yükleyin:

```bash
cd ios && pod install && cd ..
```

#### Adım 2 — Ortam Değişkenlerini (`.env`) Oluşturun

`mobile/` dizininde `.env` dosyasını oluşturup backend adresini tanımlayın (yerelde çalıştırıyorsanız bilgisayarınızın yerel ağ IP'si, canlıda Render adresi):

```env
BASE_URL=https://api.example.com
```

> `.env` dosyası `pubspec.yaml` içinde asset olarak tanımlıdır; gerçek API adresinizi veya gizli anahtarlarınızı repoya göndermeyin.

#### Adım 3 — Firebase Yapılandırması

Kendi Firebase projenizde **Cloud Messaging (FCM)** ve **Firebase Storage** servislerini etkinleştirin, ardından FlutterFire CLI ile yapılandırma dosyalarını üretin:

```bash
flutterfire configure
```

Bu komut aşağıdaki dosyaları oluşturur/günceller:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `lib/firebase_options.dart`

#### Adım 4 — Kod Üretimini Çalıştırın

`injectable` (DI) ve `json_serializable` (model serileştirme) kodlarını üretin:

```bash
dart run build_runner build --delete-conflicting-outputs
```

#### Adım 5 — Uygulamayı Çalıştırın

```bash
flutter run
```

> **Not:** Arka plan konum takibi, `SCHEDULE_EXACT_ALARM`, pil optimizasyonu muafiyeti ve gerçek FCM push bildirimleri emülatör/simülatörlerde kısıtlı çalışabileceğinden bu akışların **fiziksel cihazda** test edilmesi önerilir.

---

## Geliştirici / Ekip ve Lisans

### Proje Ekibi

| Ad Soyad | Rol | GitHub |
|---|---|---|
| [Ekrem Baş](https://www.linkedin.com/in/ekrem-bas/) | `Frontend Developer (Mobile)` | [@ekrem-bas](https://github.com/ekrem-bas) |
| [Eymen Saitoğlu](https://www.linkedin.com/in/ayman-saeid-/) | `Backend Developer` | [@aymansaeid](https://github.com/aymansaeid) |

### Lisans

Bu proje **[MIT Lisansı](LICENSE)** ile lisanslanmıştır.
