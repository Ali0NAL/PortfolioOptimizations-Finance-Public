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

## Nasil Calistirilir

1. MATLAB'i acin.
2. MATLAB current folder ayarini depo kok dizinine getirin.
3. `Scripts/MatlabScript` klasorunden calistirilacak scripti acin.
4. Secilen `.m` dosyasini calistirin.

Scriptler verileri `Data/MatlabData` klasorundeki Excel dosyalarindan okur ve
sonuc Excel dosyalarini her MATLAB scriptinin icinde tanimlanan cikti yoluna
yazar.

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
