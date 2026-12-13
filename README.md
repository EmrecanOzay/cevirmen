# Çevirmen: Rusça · İngilizce · Türkçe, çevrimdışı iPhone çevirmeni

Uygulama Swift ile yazıldı ve tamamen Apple'ın cihaz içindeki motorlarıyla çalışır:

| Özellik | Motor | İnternet |
|---|---|---|
| Yazılı çeviri (6 yön: RU⇄EN⇄TR) | Apple Translation | Paket bir kez indirildikten sonra **gerekmez** |
| Sesle konuşma → yazı | Apple Speech (cihaz içi) | Dikte modeli indirildikten sonra **gerekmez** |
| Sesli okuma | iOS sesleri (Premium/Gelişmiş otomatik seçilir) | **Gerekmez** |
| Fotoğraftan / kameradan yazı okuma | Apple Vision | **Gerekmez** |
| Geçmiş, favoriler, arama | SwiftData (telefonda) | **Gerekmez** |

Ayrıca dilleri tek dokunuşla değiştirme, yazarken anında çeviri, kopyalama, paylaşma ve karşındakine göstermek için **büyük yazı ekranı** var.

**Gereken:** iOS 18 veya üstü bir iPhone, bir Windows bilgisayar, USB kablosu, ücretsiz bir GitHub hesabı ve Apple ID.

---

## 1. adım: Uygulamayı bulutta derle (GitHub, ücretsiz, ~10 dk)

Mac olmadığı için derlemeyi GitHub'ın Mac sunucuları yapar.

1. **github.com** adresinde ücretsiz hesap aç ve giriş yap.
2. Sağ üstteki **+** › **New repository**. Ad olarak `cevirmen` yaz, **Public** seç ve **Create repository**'ye bas.
   *(Public'te Mac derleme süresi ücretsizdir. Private da olur ama ayda sınırlı Mac dakikası var; her derleme ~5–10 dk sürer.)*
3. Açılan sayfada **"uploading an existing file"** bağlantısına tıkla.
4. Zip'i açtığın **Cevirmen** klasörünün **içindekilerin hepsini** seç (`.github`, `Cevirmen`, `project.yml`, `README.md`, `.gitignore`) ve sayfaya sürükle. Ardından **Commit changes**'e bas.
   - Listede `.github/workflows/build-ipa.yml` görünmeli. Görünmüyorsa Chrome ya da Edge ile tekrar sürükle.
5. Üstteki **Actions** sekmesine geç. "Workflows aren't being run…" uyarısı çıkarsa **I understand… enable** düğmesine bas. Sonra soldan **iPhone IPA derle** › **Run workflow** yolunu izle.
6. 5–10 dakika bekle:
   - ✅ **Yeşil tik:** Çalışmaya tıkla, sayfanın altındaki **Artifacts** bölümünden **Cevirmen-ipa**'yı indir. Zip'i aç, içinden **Cevirmen.ipa** çıkacak.
   - ❌ **Kırmızı çarpı:** **derleme-hata-kaydi** dosyasını indir (ya da hata satırlarının ekran görüntüsünü al) ve Claude'a gönder. Düzeltilmiş dosyaları alıp aynı yere tekrar yüklersin.

## 2. adım: Windows'u hazırla (bir kerelik)

1. **iTunes** ve **iCloud**'u Apple'ın sitesinden kur, **Microsoft Store sürümünü değil**. Store sürümleri yüklüyse önce kaldır.
   - iTunes: https://www.apple.com/itunes/download/win64
2. **Sideloadly**'yi https://sideloadly.io adresinden indirip kur.
3. iPhone'u kabloyla bağla, kilidini aç ve **"Bu Bilgisayara Güven"** de.

## 3. adım: iPhone'a kur

1. Sideloadly'yi aç. **Cevirmen.ipa**'yı soldaki IPA alanına sürükle.
2. **Apple account** kutusuna Apple ID'ni yaz ve **Start**'a bas. Şifre ve doğrulama kodu istenecek.
   - İstersen bu iş için ayrı, ücretsiz bir Apple ID açıp onu kullanabilirsin.
3. iPhone'da:
   - **Ayarlar › Gizlilik ve Güvenlik › Geliştirici Modu**'nu aç ve telefonu yeniden başlat.
   - **Ayarlar › Genel › VPN ve Cihaz Yönetimi** › Apple ID'ne dokun › **Güven**.
4. Ana ekranda **Çevirmen** simgesi belirir. 🎉

## 4. adım: İlk açılış (bir kerelik, internet varken)

1. Uygulamada **Ayarlar** sekmesini aç ve üç dil çiftine de **İndir** de. Hepsinde yeşil tik görünmeli.
2. **Sesle konuşma** bölümünde "İnternet gerekli" yazan dil varsa: iPhone **Ayarlar › Genel › Klavye › Klavyeler › Yeni Klavye Ekle** yolundan o dili ekle ve **Dikte**'yi aç. iPhone modeli kendisi indirir.
3. Daha doğal ses için iPhone **Ayarlar › Erişilebilirlik › Seslendirilen İçerik › Sesler** bölümünde Türkçe, Rusça ve İngilizce için **Gelişmiş** ya da **Premium** sesi indir.
4. **Uçak modunu** açıp dene: her şey internetsiz çalışmalı.

---

## 7 gün kuralı (ücretsiz Apple ID)

Ücretsiz Apple ID ile kurulan uygulama **7 gün** çalışır. Süre dolmadan iPhone'u bağlayıp Sideloadly'de aynı IPA ile tekrar **Start**'a basman yeterli. Kayıtların silinmez.
- Sideloadly'nin **otomatik yenileme** özelliği de var. Bunun için bilgisayarın açık olması ve aynı Wi‑Fi'da bulunması gerekir.
- Kalıcı çözüm **Apple Developer Programı**'dır (yıllık ücretli). Uygulama 1 yıl çalışır ve TestFlight ile kurulabilir.

## Bilinmesi gerekenler
- Fotoğraftan okuma Rusça ve İngilizce yazılarda çok iyidir. Türkçe yazılarda ş, ğ, ı gibi harfler iOS sürümüne göre ara sıra yanlış okunabilir. Okunan metni çevirmeden önce düzeltebilirsin.
- Çok satırlı metinler (menü, tabela) satır satır çevrilir, böylece düzen korunur.
- Hiçbir metin sunucuya gitmez, her şey telefonda işlenir.
