# Portfolio Optimizations - Finance

Bu depo, portfoy optimizasyonu deneylerinde kullanilan MATLAB veri dosyalarini
ve MATLAB algoritma kodlarini icermektedir.

## Kapsam

Dahil edilenler:

- `Data/MatlabData`: MATLAB scriptleri tarafindan kullanilan Excel veri dosyalari.
- `Scripts/MatlabScript`: Optimizasyon algoritmalarinin MATLAB uygulamalari.
- `Algoritmalar.jpg`: Orijinal proje notlarinda kullanilan referans gorsel.

Dahil edilmeyenler:

- Uretilmis cikti Excel dosyalari.
- Eski deney klasorleri.
- Python deneme scriptleri.
- Sıkıştırılmış arsivler ve gecici dosyalar.

## Onemli Lisans Bildirimi

Bu depo yalnizca akademik inceleme ve seffaflik amaciyla herkese acik
paylasilmistir.

Kodlar ve veri setleri acik kaynak degildir. Telif hakki sahibinden onceden
yazili izin alinmadan bu calismanin kopyalanmasi, yeniden dagitilmasi, baska
bir yerde yayinlanmasi, alt lisans verilmesi, satilmasi veya baska bir projede
kullanilmasi yasaktir.

Bu depodaki herhangi bir dosyayi kullanmadan once `LICENSE` ve `NOTICE.md`
dosyalarini okuyunuz.

## Proje Yapisi

```text
Data/
  MatlabData/
    1v8/ ... 1v24/
    Orijinial/
Scripts/
  MatlabScript/
    ABC.m
    BA.m
    BBBC.m
    BBO.m
    BH.m
    CBO.m
    CFO.m
    DA.m
    DE.m
    ES.m
    FA.m
    GbSA.m
    GE.m
    GP.m
    GSA.m
    GWO.m
    HS.m
    ICA.m
    PBIL.m
    PSO.m
    SA.m
    SBA.m
    TLBO.m
    TS.m
```

## Nasıl İndirilir ve Çalıştırılır

Bu bölüm, GitHub ve MATLAB kullanımı konusunda temel seviye bilgiye sahip
olmayan kullanıcılar için adım adım hazırlanmıştır.

### 1. GitHub Üzerinden Dosyaları İndirme

1. İnternet tarayıcınızdan bu GitHub deposunun sayfasını açın.
2. Sayfanın sağ üst tarafına yakın konumda bulunan yeşil `Code` düğmesine
   tıklayın.
3. Açılan menüde `Download ZIP` seçeneğine tıklayın.
4. Bilgisayarınıza `.zip` uzantılı bir dosya indirilecektir.
5. İndirilen `.zip` dosyasına sağ tıklayın ve `Extract All`, `Tümünü Ayıkla`
   veya benzer isimli seçeneği kullanarak dosyaları bir klasöre çıkarın.
6. Çıkarılan klasörün içinde `Data`, `Scripts`, `README.md`, `LICENSE` ve
   `NOTICE.md` dosyaları/klasörleri görülmelidir.

Not: Git bilen kullanıcılar isterse depoyu `git clone` komutu ile de
indirebilir. Ancak temel kullanım için `Code > Download ZIP` yöntemi yeterlidir.

### 2. Klasör İçeriğini Kontrol Etme

Dosyalar çıkarıldıktan sonra ana klasör yapısı aşağıdaki gibi olmalıdır:

```text
PortfolioOptimizations-Finance-Public/
  Data/
    MatlabData/
    OutputData/
  Scripts/
    MatlabScript/
  README.md
  LICENSE
  NOTICE.md
```

`Data/MatlabData` klasöründe algoritmaların kullanacağı Excel veri dosyaları
bulunur. `Scripts/MatlabScript` klasöründe çalıştırılacak MATLAB `.m` dosyaları
bulunur. `Data/OutputData` klasörü ise scriptler çalıştırıldığında oluşacak
sonuç Excel dosyaları için ayrılmıştır.

### 3. MATLAB'da Projeyi Açma

1. MATLAB programını açın.
2. MATLAB ana ekranında sol tarafta veya üst bölümde bulunan `Current Folder`
   alanını bulun.
3. `Browse for Folder`, klasör simgesi veya adres çubuğu üzerinden indirdiğiniz
   proje klasörünü seçin.
4. Seçilmesi gereken klasör, `Data` ve `Scripts` klasörlerini doğrudan içinde
   bulunduran ana klasördür.

Örnek doğru klasör:

```text
C:\Users\KullaniciAdi\Downloads\PortfolioOptimizations-Finance-Public
```

MATLAB `Current Folder` bu ana klasöre ayarlanmazsa scriptler veri dosyalarını
bulamayabilir. Çünkü kodların içinde veri yolları `Data/MatlabData/...` şeklinde
ana klasöre göre tanımlanmıştır.

### 4. MATLAB Scriptlerini Açma

1. MATLAB içinde `Current Folder` panelinden `Scripts` klasörünü açın.
2. Ardından `MatlabScript` klasörünü açın.
3. Çalıştırmak istediğiniz algoritma dosyasına çift tıklayın.
4. Dosya açıldıktan sonra `Run` düğmesine basmadan önce MATLAB `Current Folder`
   ayarının tekrar proje ana klasörünü gösterdiğini kontrol edin.

Örnek script dosyaları:

- `PSO.m`
- `ABC.m`
- `DE.m`
- `ICA.m`
- `GWO.m`
- `TLBO.m`

Her `.m` dosyası tek başına çalıştırılabilecek şekilde hazırlanmıştır. Örneğin
`PSO.m` dosyası Particle Swarm Optimization algoritmasını çalıştırır.

### 5. Hızlı Test Çalıştırması

Projeyi hızlı şekilde test etmek için aşağıdaki adımlar izlenebilir:

1. MATLAB'da proje ana klasörünün `Current Folder` olarak seçili olduğundan emin
   olun.
2. `Scripts/MatlabScript/PSO.m` dosyasını açın.
3. MATLAB üst menüsündeki `Run` düğmesine basın.
4. MATLAB Command Window bölümünde sonuç değerleri yazdırılacaktır.
5. Çalışma sırasında bir iyileşme grafiği açılabilir.
6. Çalışma tamamlandığında script, sonucu kendi içinde tanımlı çıktı yoluna
   yazmaya çalışır.

Örnek olarak `PSO.m` scripti veri dosyasını şu yoldan okur:

```text
Data/MatlabData/1v24/1v24DataEmerging.xlsx
```

Aynı script sonucu şu yola yazacak şekilde tanımlanmıştır:

```text
Data/OutputData/DataEmergingOutput_PSO.xlsx
```

Test başarılıysa MATLAB Command Window içinde final amaç fonksiyonu değeri ve
en iyi portföy ağırlıkları görüntülenir.

### 6. Farklı Algoritmaları Test Etme

Başka bir algoritmayı test etmek için aynı işlem farklı `.m` dosyası üzerinde
tekrarlanır:

1. `Scripts/MatlabScript` klasöründen istenen algoritma dosyasını açın.
2. MATLAB'da `Run` düğmesine basın.
3. Command Window çıktısını ve oluşan grafiği kontrol edin.
4. Scriptin içinde tanımlı `filename`, `specifiedSheetName` ve `newExcelPath`
   satırları hangi veri dosyasının okunacağını ve sonucun nereye yazılacağını
   gösterir.

### 7. Olası Hatalar ve Kontrol Edilecek Noktalar

- `File not found` veya `Unable to open file` hatası alınırsa MATLAB `Current
  Folder` ayarı proje ana klasöründe olmayabilir.
- Excel okuma/yazma hatası alınırsa ilgili Excel dosyasının açık olmadığından
  emin olun. MATLAB aynı dosyaya yazarken Excel'de açık olan dosyalar sorun
  çıkarabilir.
- Sonuç dosyası oluşmazsa `Data/OutputData` klasörünün bulunduğunu kontrol edin.
- Algoritma her çalıştırmada farklı sonuç verebilir. Bunun nedeni scriptlerde
  rastgele başlangıç değerleri kullanılmasıdır.
- Bazı scriptlerde veri yolu, sayfa adı ve çıktı yolu kod içinde sabit olarak
  yazılmıştır. Farklı veri setiyle çalışmak için ilgili `.m` dosyasındaki bu
  satırların değiştirilmesi gerekir.

## Notlar

- Optimizasyon algoritmalari rastgele baslangic ve rastgele guncelleme
  adimlari kullanir. Sabit bir rastgelelik tohumu eklenmedigi surece sonuclar
  farkli calistirmalarda degisebilir.
- Bu scriptler arastirma/akademik deney amacli hazirlanmistir; paketlenmis bir
  uretim kutuphanesi degildir.
- Bazi scriptlerde veri yolu, sayfa adi ve cikti yolu sabit olarak kod icinde
  tanimlanmistir.

## Algoritmalar

MATLAB scriptleri asagidaki algoritmalar icin uygulama veya deney varyantlari
icerir:

ABC, BA, BBBC, BBO, BH, CBO, CFO, DA, DE, ES, FA, GbSA, GE, GP, GSA, GWO, HS,
ICA, PBIL, PSO, SA, SBA, TLBO ve TS.
