<p align="left">
  <img src="assets/icon.png" alt="Sphera uygulama simgesi" width="76" />
</p>

# Sphera

<p align="left">
  <a href="README.md">English</a> · <strong>Türkçe</strong>
</p>

[![macOS](https://img.shields.io/badge/macOS-13.0%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white)](https://swift.org/)
[![CI](https://github.com/fahrettinaltay/sphera/actions/workflows/ci.yml/badge.svg)](https://github.com/fahrettinaltay/sphera/actions/workflows/ci.yml)
[![Lisans: MIT](https://img.shields.io/badge/Lisans-MIT-22C55E.svg)](LICENSE)
[![GitHub Sponsors](https://img.shields.io/badge/Sponsor-GitHub-EA4AAA?logo=github-sponsors&logoColor=white)](https://github.com/sponsors/fahrettinaltay)
[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-Destek%20Ol-FFDD00?logo=buy-me-a-coffee&logoColor=000000)](https://buymeacoffee.com/fahrettinaltay)

**Sphera**, canlı **GitHub katkı (contribution) grafiğini**, aktif serini (streak) ve günlük commit aktiviteni doğrudan macOS masaüstü duvar kağıdının üzerine çizen hafif ve tamamen native bir uygulamadır. Tüm çalışma alanlarında (Spaces) masaüstü ikonlarının hemen altında durur ve boştayken fiilen **%0 CPU** tüketir.

<p align="center">
  <img src="assets/preview.png" alt="Sphera masaüstü duvar kağıdı önizlemesi" width="880" />
</p>

---

## Özellikler

- **Gerçek Duvar Kağıdı Katmanı:** Dock'ta ve `Cmd + Tab` listesinde görünmeden (`LSUIElement`) menü çubuğunda sessizce çalışır; duvar kağıdının üstünde, masaüstü ikonlarının altında sabit kalır.
- **Sıfır Kasma, Metal Çizim:** Ekranın tamamını kaplayan pencere yerine yalnızca kart boyutunda çerçevesiz `NSWindow` ve ~371 kareyi tek GPU geçişinde çizen SwiftUI `Canvas` kullanır. Masaüstünde seçim kutusu sürüklerken takılma yapmaz.
- **Serbest Taşıma & Çoklu Monitör Desteği:** `⌘M` (**Move Widget**) ile kilidi açıp kartı ekranın (veya bağlı ikinci monitörün) istediğin noktasına sürükleyebilirsin; ekran dışına taşmasını engelleyen akıllı sınır koruması ve 7 hazır konum için yumuşak kayma animasyonu içerir.
- **Özelleştirilebilir Görünüm:**
  - **5 Tema:** GitHub Emerald, Ocean Cyan, Sunset Amber, Orchid Purple, Monochrome Ice
  - **3 Kart Stili:** Frosted Glass (`NSVisualEffectView`), Dark Matte, Minimal Floating
  - **3 Zaman Aralığı:** Son 12 Ay, Son 6 Ay, Son 3 Ay
- **Anında Açılış & Canlı İstatistikler:** Toplam katkı, aktif seri, en uzun seri ve bugünkü commit sayısını gösterir. Son veriyi yerel olarak önbelleklediği için Mac açıldığında internet gelmeden bile ekranda anında görünür.
- **%100 Yerel ve Gizlilik Odaklı:** Harici sunucu, analitik veya takip yok. Sadece okuma yetkili GitHub token'ın yalnızca kendi Mac'inde `0600` (sadece kullanıcı okuyabilir) izniyle saklanır.

---

## Kurulum

### Gereksinimler
- macOS 13.0 (Ventura) veya üzeri
- Swift 5.9+ (Xcode Command Line Tools: `xcode-select --install`)

### Tek Komutla Kurulum (Önerilen)

```bash
git clone https://github.com/fahrettinaltay/sphera.git
cd sphera
./install.sh
```

Bu komut `Sphera.app` uygulamasını release modunda derleyip `~/Applications/Sphera.app` konumuna kurar, her Mac açılışında terminal gerekmeden otomatik başlaması için `LaunchAgent` kaydını oluşturur ve uygulamayı hemen başlatır.

### Kurmadan Önce Deneme (Demo Modu)

GitHub hesabını bağlamadan önce kendi duvar kağıdının üzerinde temaları, stilleri ve serbest taşımayı denemek için:

```bash
swift run Sphera --demo
```

---

## GitHub Hesabını Bağlama (15 Saniye)

**Sphera** ilk açılışta seni yönlendiren kurulum penceresini otomatik olarak açar:

1. Penceredeki **"Open GitHub Token Page ↗"** butonuna tıkla (veya [hazır doldurulmuş GitHub token bağlantısını](https://github.com/settings/tokens/new?description=Sphera&scopes=read:user) aç).
2. **"Generate token"** butonuna bas *(public katkılar için `read:user` yeterlidir; private repolarındaki commit'lerin de sayılmasını istersen ek olarak `repo` kutucuğunu işaretleyebilirsin)*.
3. GitHub kullanıcı adını ve `ghp_…` token'ını Sphera'ya yapıştırıp **Save**'e tıkla.

Bilgilerin yalnızca kendi bilgisayarında `~/Library/Application Support/Sphera/config.json` dosyasında (`0600` izinli) saklanır ve istediğin zaman menü çubuğundan (`⊞` → **GitHub Settings…**) güncellenebilir.

---

## Menü Çubuğu Kontrolleri

macOS üst menü çubuğundaki ızgara (`⊞`) ikonuna tıklayarak her şeye ulaşabilirsin:

| Seçenek | Kısayol | Açıklama |
| --- | --- | --- |
| **Refresh Now** | `⌘R` | Verileri anında yeniler (ayrıca 30 dk'da bir ve uykudan uyanınca otomatik yenilenir) |
| **Move Widget (Drag Freely)** | `⌘M` | Serbest taşıma modunu açar; istediğin yere sürükleyip **Done** veya `Esc` ile kilitle |
| **Time Range** | — | Son 12 Ay, 6 Ay veya 3 Ay görünümüne geçiş |
| **Snap Position** | — | Alt/Üst Orta, Köşeler veya Merkez konumuna yumuşak geçiş |
| **Theme** | — | 5 renk paletinden birini seç |
| **Card Style** | — | Frosted Glass, Dark Matte veya Minimal Floating |
| **Launch at Login** | — | Mac açılışında otomatik başlatmayı aç/kapat |
| **GitHub Settings…** | `⌘,` | Kullanıcı adı veya Personal Access Token güncelle |
| **Quit Sphera** | `⌘Q` | Uygulamayı kapat (Spotlight'tan `Sphera` yazarak tekrar açabilirsin) |

---

## Mimari

Sphera, **SOLID** prensipleri ve Clean Architecture katmanlarına uygun modüler bir **Swift Package** olarak yapılandırılmıştır:

```text
Sources/
├── Sphera/
│   └── SpheraApp.swift                  # Composition Root (Dependency Injection)
└── SpheraCore/
    ├── Domain/
    │   ├── Models.swift                 # Saf domain modelleri ve streak hesaplamaları
    │   ├── Preferences.swift            # Tema, zaman aralığı, konum ve kart stilleri
    │   └── Protocols.swift              # Ayrıştırılmış protokoller (ISP & DIP)
    ├── Data/
    │   ├── GitHubGraphQLFetcher.swift   # GitHub GraphQL API istemcisi
    │   ├── DemoContributionFetcher.swift# Demo üreticisi ve bellek içi test sınıfları (LSP)
    │   ├── LocalFileStorage.swift       # 0600 kimlik deposu ve çevrimdışı önbellek
    │   └── UserDefaultsPreferencesStore.swift
    ├── System/
    │   ├── LaunchAgentManager.swift     # macOS LaunchAgent yönetimi
    │   ├── ScreenBoundsHelper.swift     # Test edilebilir çoklu monitör sınır hesapları
    │   └── DraggableDesktopWindow.swift # Kart boyutlu, sürüklenebilir masaüstü penceresi
    └── Presentation/
        ├── Themes.swift                 # Genişletilebilir renk paletleri (OCP)
        ├── CalendarFormatter.swift      # Çakışmasız ay etiketleri ve formatlayıcılar
        ├── ContributionViewModel.swift  # Protokol tabanlı durum ve zamanlayıcı yönetimi
        ├── GlassBackgroundView.swift    # Native NSVisualEffectView cam katmanı
        ├── DesktopHeatmapView.swift     # Tek geçişli Metal Canvas ısı haritası
        ├── StatusBarController.swift    # Menü çubuğu kontrolcüsü
        ├── CredentialsDialog.swift      # Rehberli ilk açılış kurulum penceresi
        └── AppDelegate.swift            # Pencere animasyonları ve sistem dinleyicileri
Tests/
└── SpheraTests/
    └── SpheraCoreTests.swift            # Swift Testing birim testleri
```

### Testleri Çalıştırma

```bash
swift test --enable-swift-testing --disable-xctest
```

---

## Kaldırma

```bash
./uninstall.sh          # LaunchAgent'ı durdurur ve ~/Applications/Sphera.app'i siler
./uninstall.sh --purge  # Yerel ayar, önbellek ve log dosyalarını da temizler
```

---

## Destek Ol

**Sphera** masaüstünü güzelleştiriyorsa ve açık kaynak macOS araçlarının gelişmesine destek olmak istersen:

[![GitHub Sponsors](https://img.shields.io/badge/💖%20GitHub%20Sponsors-fahrettinaltay-EA4AAA?style=for-the-badge&logo=github-sponsors&logoColor=white)](https://github.com/sponsors/fahrettinaltay)
[![Buy Me a Coffee](https://img.shields.io/badge/☕%20Buy%20Me%20a%20Coffee-fahrettinaltay-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=000000)](https://buymeacoffee.com/fahrettinaltay)

---

## Lisans

MIT © 2026 [Fahrettin Altay](https://github.com/fahrettinaltay)
