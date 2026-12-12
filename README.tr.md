<div align="center">

<img src="assets/banner.png" alt="Windows Wi-Fi & Hotspot Gecikme Optimizasyonu Banner" width="100%" />

# ⚡ Windows Wi-Fi & Hotspot Gecikme Optimizasyonu

**Windows 10/11 bilgisayarlarda Wi-Fi ve mobil hotspot (5G/4.5G) kaynaklı ping sıçramalarını, jitter (dalgalanma) sorunlarını ve arka plan kuyruk şişmesini (*bufferbloat*) azaltan tek dosyalık, kurulumsuz optimizasyon aracı.**

[![Son Sürüm](https://img.shields.io/github/v/release/EksiiDev/win-wifi-latency-optimizer?style=for-the-badge&color=2ea44f&label=S%C3%BCr%C3%BCm)](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest)
[![CI Durumu](https://img.shields.io/github/actions/workflow/status/EksiiDev/win-wifi-latency-optimizer/ci.yml?branch=main&style=for-the-badge&label=CI)](https://github.com/EksiiDev/win-wifi-latency-optimizer/actions/workflows/ci.yml)
[![Lisans: MIT](https://img.shields.io/badge/Lisans-MIT-blue.svg?style=for-the-badge)](LICENSE)
[![Platform](https://img.shields.io/badge/Windows-10%20%2F%2011-0078D6?style=for-the-badge&logo=windows)](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/Tek%20Dosya-.bat%20%2B%20PowerShell-5391FE?style=for-the-badge)](WiFi-Latency-Optimizer.bat)

[🇬🇧 English](README.md) | **🇹🇷 Türkçe**

[Son Sürüm `.bat` İndir](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest) · [Hata Bildir](https://github.com/EksiiDev/win-wifi-latency-optimizer/issues/new?template=bug_report.yml) · [Özellik Öner](https://github.com/EksiiDev/win-wifi-latency-optimizer/issues/new?template=feature_request.yml)

</div>

---

## 📋 İçindekiler

- [Wi-Fi ve Hotspot'ta Ping Neden Dalgalanır?](#-wi-fi-ve-hotspotta-ping-neden-dalgalanır)
- [Ölçülmüş Öncesi / Sonrası Sonuçlar](#-ölçülmüş-öncesi--sonrası-sonuçlar)
- [Özellikler ve Uygulanan Ayarlar](#-özellikler-ve-uygulanan-ayarlar)
- [Hızlı Başlangıç](#-hızlı-başlangıç)
- [Canlı Terminal Demosu](#-canlı-terminal-demosu)
- [Desteklenen Wi-Fi Kartları](#-desteklenen-wi-fi-kartları)
- [Güvenlik, Şeffaflık, Otomatik Yedek ve Geri Alma](#-güvenlik-şeffaflık-otomatik-yedek-ve-geri-alma)
- [Geliştirme ve Sürüm Süreci](#-geliştirme-ve-sürüm-süreci)
- [Lisans](#-lisans)

---

## 🔍 Wi-Fi ve Hotspot'ta Ping Neden Dalgalanır?

Modeminiz veya 5G/4.5G telefon hattınız hızlı ve düşük gecikmeli olsa bile Windows bilgisayarlarda sık sık ani ping sıçramaları (`30 ms → 150+ ms`), dalgalı ping (*jitter*) ve takılmalar yaşanabilir. Çoğu zaman sorun **paketler daha yerel ağdan çıkmadan** oluşur:

```mermaid
flowchart LR
    PC["Windows Bilgisayar<br/>Paket Birleştirme + MIMO SMPS<br/>+ Arka Plan Gezinme Taraması<br/>+ Tarifesiz Güncelleme Trafiği"]
    -->|"Yerel Wi-Fi Adımı<br/>(2.4 GHz yoğunluğu / sürücü uykusu)"| AP["Router veya 5G/4.5G Hotspot<br/>(SQM Kuyruk Yönetimi Yok)"]
    -->|"İSS / Mobil Hat"| NET["Oyun Sunucuları / Ses-Görüntü / Bulut"]
```

1. **Wi-Fi Sürücüsü Güç Tasarrufu ve Paket Bekletme:** *Paket Birleştirme*, *MIMO SMPS*, *RSC* ve *Orta Gezinme Zorlaması* gibi varsayılan ayarlar güç kazanmak için paketleri kısa süreli bekletir veya radyo taraması yapar — bu da yerel bağlantıda 15–100 ms sıçramalara yol açar.
2. **Arka Plan Kuyruk Şişmesi (*Bufferbloat*):** Windows, telefon hotspot'larını varsayılan olarak sınırsız bağlantı sandığı için arka planda Windows Update, Teslim En İyileştirme P2P ve bulut eşitlemeleri başlatıp pingi fırlatır.
3. **2.4 GHz Frekans Yoğunluğu:** 2.4 GHz üzerinden bağlanmak yoğun parazite neden olur; **5 GHz (veya 6 GHz)** bant seçimi + Windows/sürücü optimizasyonu yerel jitter'ın büyük bölümünü ortadan kaldırır.

---

## 📊 Ölçülmüş Öncesi / Sonrası Sonuçlar

5G mobil hotspot'a bağlı bir Windows 11 laptop (`Intel Wi-Fi 7 BE200`) üzerinde alınmış gerçek ölçüm sonuçları:

| Ölçüm | Öncesi (Varsayılan Windows + 2.4 GHz) | Sonrası (5 GHz + `WiFi-Latency-Optimizer.bat`) | İyileşme |
| :--- | :---: | :---: | :---: |
| **Wi-Fi Bağlantı Hızı (Alış / Gönderiş)** | `65 / 144.4 Mbps` | **`866.7 / 866.7 Mbps`** | **13.3× Alış** |
| **Yerel Gateway Ping (Ort / Maks)** | `17.9 ms` / **`99 ms`** | **`4.0 ms`** / **`16 ms`** | **%78 ort / %84 maks düşüş** |
| **Yerel Gateway Jitter** | `15.8 ms` | **`2.4 ms`** | **%85 daha stabil** |
| **İnternet `1.1.1.1` (Ort / Maks)** | `56.3 ms` / **`155 ms`** | **`28.3 ms`** *(30 paketin 29'u `21–38 ms`)* | **%50 daha düşük ort. ping** |

> Sonuçlar donanıma, çevre Wi-Fi yoğunluğuna ve operatöre göre değişebilir; ancak yerel Wi-Fi dalgalanmasını ve arka plan kuyruk şişmesini engellemek tüm çevrimiçi oyunlarda, sesli/görüntülü görüşmelerde ve gerçek zamanlı uygulamalarda belirgin akıcılık sağlar.

---

## ✨ Özellikler ve Uygulanan Ayarlar

- **Tek Taşınabilir Dosya:** Kurulum veya ek yazılım gerektirmez — tek `.bat` dosyasını herhangi bir Windows 10/11 bilgisayara kopyalayıp çalıştırabilirsiniz.
- **Otomatik Çift Dil (TR / EN):** Windows arayüz dilini otomatik algılar; menüdeki `[4]` seçeneğiyle anlık dil değiştirilebilir.
- **Güvenli Yönetici Yükseltme:** İmzalı `cmd.exe` üzerinden resmi Windows UAC izni ister, Türkçe karakterli ve boşluklu klasör yollarında (`Masaüstü`, `İndirilenler`) sorunsuz çalışır ve hata anında sessizce kapanmaz.
- **Dahili Canlı Ping & Jitter Testi:** Yerel Gateway, Cloudflare (`1.1.1.1`) ve Google (`8.8.8.8`) — veya gireceğiniz özel herhangi bir sunucu IP/alan adına — 20 paketlik eşzamanlı Min / Ort / Maks / Jitter / Kayıp testi yapar.

| Katman | Uygulanan Ayar | Etkisi |
| :--- | :--- | :--- |
| **Wi-Fi Profili** | Tarifeli Bağlantı (`cost=Fixed`) | Windows Update ve arka plan senkronizasyon sıçramalarını durdurur |
| **Windows Update** | Teslim En İyileştirme (`DODownloadMode = 0`) | Bağlantınız üzerinden P2P güncelleme paylaşımını kapatır |
| **Windows Multimedya** | `NetworkThrottlingIndex = 0xffffffff` | Ses/video açıkken ağ paketlerinin kısıtlanmasını önler |
| **Windows Oyun Modu** | `AutoGameModeEnabled = 1` | Ön plandaki gerçek zamanlı uygulamalara öncelik verir |
| **Güç Planı (Priz & Pil)** | Kablosuz Güç Tasarrufu → `En Yüksek Performans` | Prizde ve pilde Wi-Fi performans düşüşünü engeller |
| **Wi-Fi Kartı Sürücüsü** | `Paket Birleştirme` → **Devre dışı** | Paketlerin gruplanıp bekletilmesinden doğan gecikmeyi kaldırır |
| **Wi-Fi Kartı Sürücüsü** | `RSCv4 / RSCv6` → **Devre dışı** | Kablosuzda TCP birleştirme kaynaklı mikro takılmaları azaltır |
| **Wi-Fi Kartı Sürücüsü** | `MIMO Güç Tasarrufu` → **SMPS Yok** | Anten uyku/uyanma kaynaklı anlık ping fırlamalarını önler |
| **Wi-Fi Kartı Sürücüsü** | `Gezinme Zorlaması` → **En Düşük** | Periyodik arka plan kanal taramalarını minimuma indirir |
| **Wi-Fi Kartı Sürücüsü** | `Yeğlenen Bant` → **5 GHz Tercih Et** | Yoğun 2.4 GHz bandına geri düşmeyi engeller |
| **Wi-Fi Kartı Sürücüsü** | `U-APSD / PowerSaveMode` → **Devre dışı / CAM** | Destekleyen kartlarda agresif radyo uyku modunu kapatır |

> **ASLA dokunmadığı alanlar:** VPN'ler, DNS ayarları, DPI/proxy araçları, Windows Güvenlik Duvarı kuralları veya ilgisiz sistem servisleri.

---

## 🚀 Hızlı Başlangıç

1. [**Son Sürüm (Releases)**](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest) sayfasından `WiFi-Latency-Optimizer.bat` dosyasını indirin.
2. *(Önerilen)* İndirilen dosya için Windows güvenlik uyarısı çıkıyorsa:
   - Dosyaya **Sağ tık → Özellikler** → en altta **"Engellemeyi kaldır" (Unblock)** kutusunu işaretleyip **Tamam** deyin.
3. **5 GHz** (veya **6 GHz**) destekli router veya telefon hotspot'unuza bağlanın.
4. `WiFi-Latency-Optimizer.bat` dosyasına **çift tıklayın** *(veya Sağ tık → **Yönetici olarak çalıştır**)* ve UAC penceresinde **Evet** deyin.
5. Optimizasyonu uygulamak için **`[1]`**, sonucu canlı doğrulamak için **`[3]`** seçeneğini çalıştırın.

> 💡 **Mobil Hotspot İpucu:** Telefonun hotspot ayarlarından bandı **5 GHz** (veya **6 GHz**) yapın ve çevredeki ortak/yurt ağlarıyla çakışmayan benzersiz bir ağ adı (SSID) belirleyin.

---

## 🖥️ Canlı Terminal Demosu

<div align="center">
  <img src="assets/demo.gif" alt="Windows Wi-Fi & Hotspot Latency Optimizer Canlı Demo" width="820" />
</div>

### Etkileşimli Menü

```text
==================================================================
   WINDOWS WI-FI & HOTSPOT LATENCY OPTIMIZER  v1.0.0  [TR]
==================================================================
  Wi-Fi Karti   : Intel(R) Wi-Fi 7 BE200 320MHz (Wi-Fi)
  Bagli Ag      : Benim5GAgim  |  Bant: 5 GHz  |  Kanal: 149
  Hiz / Sinyal  : RX 866.7 Mbps / TX 866.7 Mbps  |  Tarifeli: Fixed
  Yedek Durumu  : Mevcut (C:\Users\...\WiFiLatencyOptimizer_Backup.json)
==================================================================

  [1] Wi-Fi & Hotspot Dusuk Gecikme Optimizasyonlarini Uygula (Yedekli)
  [2] Tum Ayarlari Eski Haline Dondur (Geri Al)
  [3] Canli Ping & Jitter Testi Yap (Gateway + 1.1.1.1 + 8.8.8.8)
  [4] Dili Degistir (Switch to English)
  [0] Cikis
```

---

## 🧩 Desteklenen Wi-Fi Kartları

Araç, her bilgisayardaki Wi-Fi sürücüsünün desteklediği gelişmiş özellikleri (`ValidDisplayValues` / `ValidRegistryValues`) canlı tarar ve yalnızca geçerli ayarları uygular:

| Üretici | Örnek Modeller | Durum |
| :--- | :--- | :---: |
| **Intel** | AX200, AX201, AX210, AX211, BE200, AC-9560 | ✅ Tam destek |
| **Realtek** | RTL8852AE / BE / CE, RTL8822CE, RTL8821CE | ✅ Otomatik güvenli eşleştirme |
| **MediaTek** | MT7921, MT7922, MT7925 (RZ608 / RZ616) | ✅ Otomatik güvenli eşleştirme |
| **Qualcomm / Killer** | QCNCM865, FastConnect 6900 / 7800 | ✅ Otomatik güvenli eşleştirme |

> 💬 **Realtek, MediaTek veya Qualcomm kart mı kullanıyorsunuz?** Öncesi/sonrası test sonuçlarınızı veya `Get-NetAdapterAdvancedProperty` çıktınızı [**GitHub Discussions**](https://github.com/EksiiDev/win-wifi-latency-optimizer/discussions) bölümünde paylaşın, `v1.1` sürümünde kart desteğini birlikte genişletelim!

---

## 🛡️ Güvenlik, Şeffaflık, Otomatik Yedek ve Geri Alma

- **%100 Açık Kaynak Düz Metin:** Sıfır şifreleme (*obfuscation*), sıfır dış indirme, sıfır telemetri. Çalıştırmadan önce Not Defteri'nde veya GitHub'da tüm satırları tek tek okuyabilirsiniz.
- **Bütünlük & VirusTotal Doğrulaması (`v1.0.1`):**
  - `WiFi-Latency-Optimizer.bat` yayınlanan SHA-256 özeti:
    ```text
    050e0c18e7bf08b4003353cde1586b6b577c594ef747a574ce48675b075ab42a
    ```
  - Çalıştırmadan önce yerel doğrulama:
    ```powershell
    (Get-FileHash .\WiFi-Latency-Optimizer.bat -Algorithm SHA256).Hash
    ```
  - Dosyayı veya hash değerini doğrudan [**VirusTotal**](https://www.virustotal.com/gui/file/050e0c18e7bf08b4003353cde1586b6b577c594ef747a574ce48675b075ab42a) üzerinden kontrol edebilirsiniz.
- **Otomatik Orijinal Yedek:** `[1]` ilk çalıştırıldığında tüm orijinal ayarlar `%USERPROFILE%\WiFiLatencyOptimizer_Backup.json` dosyasına kaydedilir; tekrar çalıştırmalarda ilk yedeğin üzerine yazılmaz.
- **Tek Tıkla Geri Alma:** **`[2]`** seçeneği tüm Windows ve Wi-Fi sürücü ayarlarını tek tıkla eski hâline döndürür.

---

## 🛠️ Geliştirme ve Sürüm Süreci

Bu repo **Conventional Commits**, [**git-cliff**](https://github.com/orhun/git-cliff) ve **GitHub Actions** altyapısını kullanır:

```powershell
# 1. Yerel Conventional Commits commit-msg kancasını etkinleştirin
powershell -ExecutionPolicy Bypass -File .\scripts\setup-hooks.ps1

# 2. Yerel doğrulama testlerini çalıştırın (UTF-8 BOM yok, CRLF, PowerShell AST, TR/EN testi)
powershell -ExecutionPolicy Bypass -File .\scripts\validate.ps1
```

Yeni bir sürüm etiketi (`v1.0.0` vb.) push edildiğinde GitHub Actions otomatik doğrulama yapar, `git-cliff` ile sürüm notlarını oluşturur, SHA-256 doğrulama koduyla birlikte `.bat` ve `.zip` paketini Releases sayfasında yayınlar. Ayrıntılar için [CONTRIBUTING.md](CONTRIBUTING.md) dosyasına bakabilirsiniz.

---

## 📄 Lisans

**MIT Lisansı** altında dağıtılmaktadır. Ayrıntılar için [LICENSE](LICENSE) dosyasına bakın.

---

<div align="center">

**Bu araç pinginizi düşürdüyse veya hotspot takılmalarını çözdüyse:**
Benzer sorun yaşayanların bulabilmesi için repoya **⭐ Star (Yıldız)** bırakabilirsiniz!

</div>
