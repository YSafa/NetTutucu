import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../bilesenler/bicim.dart';
import '../bilesenler/sayfa.dart';
import '../bilesenler/sekme_uyarisi.dart';
import '../modeller/deneme.dart';
import '../modeller/net_hesabi.dart';
import '../modeller/sinav_sablonu.dart';
import '../veri/depo.dart';
import '../veri/kimlik.dart';

/// Bir dersin doğru ve yanlış kutuları.
class _DersGirdisi {
  /// Kutular [ilk] sonuçla dolu gelir; yeni denemede hepsi 0'dır.
  _DersGirdisi(this._ilk)
    : dogru = TextEditingController(text: _sayiMetni(_ilk.dogru)),
      yanlis = TextEditingController(text: _sayiMetni(_ilk.yanlis));

  final DersSonucu _ilk;
  final TextEditingController dogru;
  final TextEditingController yanlis;
  final odak = FocusNode();

  Ders get ders => _ilk.ders;

  /// 0 boş kutu olarak gösterilir ki silmeden doğrudan yazılabilsin.
  static String _sayiMetni(int sayi) => sayi == 0 ? '' : '$sayi';

  bool get bos => dogru.text.isEmpty && yanlis.text.isEmpty;

  /// Boş kutu 0 sayılır.
  DersSonucu get sonuc => DersSonucu(
    ders,
    dogru: int.tryParse(dogru.text) ?? 0,
    yanlis: int.tryParse(yanlis.text) ?? 0,
  );

  /// Sayılar ilk halinden farklı mı? Boş kutu ile 0 aynı sayılır.
  bool get degisti => sonuc.dogru != _ilk.dogru || sonuc.yanlis != _ilk.yanlis;

  /// Sayılar geçersizse kullanıcıya gösterilecek hata, geçerliyse null.
  String? get hata {
    try {
      sonuc.denetle();
      return null;
    } on GecersizSonucHatasi catch (hata) {
      return hata.mesaj;
    }
  }

  void kapat() {
    dogru.dispose();
    yanlis.dispose();
    odak.dispose();
  }
}

/// Deneme formu: seçili sınav için yeni deneme ekler veya [duzenlenen]
/// denemeyi düzenler.
class DenemeEkleEkrani extends StatefulWidget {
  const DenemeEkleEkrani({super.key, this.duzenlenen});

  /// Verilmezse yeni deneme eklenir.
  final Deneme? duzenlenen;

  @override
  State<DenemeEkleEkrani> createState() => _DenemeEkleEkraniState();
}

class _DenemeEkleEkraniState extends State<DenemeEkleEkrani> {
  late final Deneme? _duzenlenen = widget.duzenlenen;

  late final _ad = TextEditingController(text: _duzenlenen?.ad);
  final _adOdagi = FocusNode();
  late final _yayin = TextEditingController(text: _duzenlenen?.yayin);
  final DateTime _bugun = DateUtils.dateOnly(DateTime.now());
  late final DateTime _ilkTarih = switch (_duzenlenen?.tarih) {
    null => _bugun,
    final gun => DateTime(gun.year, gun.month, gun.day),
  };
  late DateTime _tarih = _ilkTarih;

  // Sınav form açılırken belirlenir ve form boyunca değişmez. Düzenlemede
  // güncel şablon değil, denemenin içinde saklanan kopya kullanılır.
  late final SinavSablonu _sablon =
      _duzenlenen?.sablon ?? DepoKapsami.oku(context).seciliSablon;
  late final Map<String, _DersGirdisi> _girdiler = {
    // Önce bütün dersler boş kutuyla gelir: yeni denemede hiçbirinin, bozuk
    // bir kayıtta bazılarının sonucu yoktur. Kayıtlı sonuçlar üstüne yazılır.
    for (final ders in _sablon.dersler)
      ders.kimlik: _DersGirdisi(DersSonucu(ders, dogru: 0, yanlis: 0)),
    for (final sonuc in _duzenlenen?.sonuclar ?? const <DersSonucu>[])
      sonuc.ders.kimlik: _DersGirdisi(sonuc),
  };

  /// Kaydet'e en az bir kez basıldı mı? Boş alan uyarıları ondan önce çıkmaz.
  bool _denendi = false;
  bool _kaydediliyor = false;

  bool get _adBos => _ad.text.trim().isEmpty;

  /// Yeni denemede en az bir kutu doldurulmalı. Düzenlemede aranmaz: hepsi 0
  /// olan kayıtlı bir denemenin adı veya tarihi de düzeltilebilmeli.
  bool get _sonucEksik =>
      _duzenlenen == null && _girdiler.values.every((girdi) => girdi.bos);
  bool get _dersHatasiVar =>
      _girdiler.values.any((girdi) => girdi.hata != null);

  /// Formda kaybolacak bir bilgi var mı?
  bool get _degisti =>
      _ad.text != (_duzenlenen?.ad ?? '') ||
      _yayin.text != (_duzenlenen?.yayin ?? '') ||
      _tarih != _ilkTarih ||
      _girdiler.values.any((girdi) => girdi.degisti);

  @override
  void dispose() {
    sekmeUyarisiniAyarla(acik: false);
    _ad.dispose();
    _adOdagi.dispose();
    _yayin.dispose();
    for (final girdi in _girdiler.values) {
      girdi.kapat();
    }
    super.dispose();
  }

  /// Her değişiklikte netleri, hataları ve çıkış uyarısını tazeler.
  void _tazele([String? _]) {
    setState(() {});
    sekmeUyarisiniAyarla(acik: _degisti);
  }

  Future<void> _tarihSec() async {
    final secilen = await showDatePicker(
      context: context,
      initialDate: _tarih,
      firstDate: DateTime(2000),
      // İleri tarihli deneme olmaz. Cihazın saati geri alınmışsa kayıtlı tarih
      // bugünden ileride olabilir; takvim o zaman kayıtlı tarihe kadar açılır.
      lastDate: _ilkTarih.isAfter(_bugun) ? _ilkTarih : _bugun,
    );
    if (secilen == null || !mounted) return;
    _tarih = secilen;
    _tazele();
  }

  /// Yarım kalmış formdan çıkmadan önce sorar.
  Future<void> _cikisiSor() async {
    final cik = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Formdan çıkılsın mı?'),
        content: Text(
          _duzenlenen == null
              ? 'Girdiğin bilgiler kaydedilmeyecek.'
              : 'Yaptığın değişiklikler kaydedilmeyecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Forma dön'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kaydetmeden çık'),
          ),
        ],
      ),
    );
    if (cik == true && mounted) Navigator.pop(context);
  }

  Future<void> _kaydet() async {
    setState(() => _denendi = true);

    // Sorun varsa ilk sorunlu kutuya git; hata metinleri ekranda görünür.
    if (_adBos) return _adOdagi.requestFocus();
    for (final girdi in _girdiler.values) {
      if (girdi.hata != null) return girdi.odak.requestFocus();
    }
    if (_sonucEksik) return;

    final depo = DepoKapsami.oku(context);
    final mesajlar = ScaffoldMessenger.of(context);
    final yayin = _yayin.text.trim();
    setState(() => _kaydediliyor = true);
    try {
      await depo.denemeKaydet(
        Deneme(
          // Düzenlemede kimlik ve eklenme zamanı aynı kalır.
          kimlik: _duzenlenen?.kimlik ?? yeniKimlik(),
          ad: _ad.text.trim(),
          yayin: yayin.isEmpty ? null : yayin,
          tarih: _tarih,
          eklenmeZamani: _duzenlenen?.eklenmeZamani ?? DateTime.now(),
          sablon: _sablon,
          sonuclar: [for (final girdi in _girdiler.values) girdi.sonuc],
        ),
      );
    } catch (hata, iz) {
      FlutterError.reportError(FlutterErrorDetails(exception: hata, stack: iz));
      if (!mounted) return;
      // Form açık kalır; girilenler kaybolmaz.
      setState(() => _kaydediliyor = false);
      mesajlar.showSnackBar(
        const SnackBar(content: Text('Deneme kaydedilemedi. Tekrar dene.')),
      );
      return;
    }
    if (!mounted) return;
    mesajlar.showSnackBar(
      SnackBar(
        content: Text(
          _duzenlenen == null ? 'Deneme kaydedildi.' : 'Deneme güncellendi.',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_degisti && !_kaydediliyor,
      onPopInvokedWithResult: (kapandi, _) {
        // Kayıt sürerken çıkış sorulmaz; bitince form kendiliğinden kapanır.
        if (!kapandi && !_kaydediliyor) _cikisiSor();
      },
      child: Scaffold(
        // Geri düğmesini AppBar kendiliğinden ekler.
        appBar: AppBar(),
        body: Sayfa(
          baslik: _duzenlenen == null ? 'Deneme ekle' : 'Denemeyi düzenle',
          aciklama:
              '${_sablon.ad} denemenin bilgilerini ve sonuçlarını '
              '${_duzenlenen == null ? 'gir' : 'güncelle'}.',
          icerik: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bilgiler(),
              const SizedBox(height: 16),
              _dersler(),
              const SizedBox(height: 16),
              _toplam(),
            ],
          ),
        ),
      ),
    );
  }

  /// Ad, yayın ve tarih kartı.
  Widget _bilgiler() {
    // Çok uzun adlar listeyi bozmasın.
    final uzunlukSiniri = [LengthLimitingTextInputFormatter(160)];
    final alanlar = [
      TextField(
        key: const ValueKey('ad'),
        controller: _ad,
        focusNode: _adOdagi,
        onChanged: _tazele,
        inputFormatters: uzunlukSiniri,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: 'Deneme adı',
          hintText: 'Örn. ${_sablon.ad} Genel Deneme 7',
          errorText: _denendi && _adBos ? 'Deneme adını gir.' : null,
        ),
      ),
      TextField(
        key: const ValueKey('yayin'),
        controller: _yayin,
        onChanged: _tazele,
        inputFormatters: uzunlukSiniri,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: 'Yayın (isteğe bağlı)',
          hintText: 'Örn. 345 Yayınları',
        ),
      ),
      // Tarih elle silinemez, bu yüzden hiçbir zaman boş kalmaz.
      Semantics(
        button: true,
        child: InkWell(
          key: const ValueKey('tarih'),
          onTap: _tarihSec,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Tarih',
              suffixIcon: Icon(Icons.calendar_today_outlined, size: 20),
            ),
            child: Text(tarihYaz(context, _tarih)),
          ),
        ),
      ),
    ];
    return _Kart(
      baslik: 'Deneme bilgileri',
      icerik: LayoutBuilder(
        builder: (_, sinirlar) => sinirlar.maxWidth >= 640
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [for (final alan in alanlar) Expanded(child: alan)],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: alanlar,
              ),
      ),
    );
  }

  /// Bölümlere ayrılmış doğru/yanlış kutuları.
  Widget _dersler() {
    final renkler = Theme.of(context).colorScheme;
    final soluk = TextStyle(color: renkler.onSurfaceVariant);
    final kural = _sablon.yanlisKurali;
    return _Kart(
      baslik: 'Ders sonuçları',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            kural == 0
                ? 'Yanlışlar doğru sayısını etkilemez.'
                : 'Net = doğru − yanlış ÷ $kural. Boş kutu 0 sayılır.',
            style: soluk,
          ),
          const SizedBox(height: 16),
          _DersSatiri(
            ders: Text('Ders', style: soluk),
            dogru: Text('Doğru', textAlign: TextAlign.center, style: soluk),
            yanlis: Text('Yanlış', textAlign: TextAlign.center, style: soluk),
            net: Text(
              kural == 0 ? 'Doğru sayısı' : 'Net',
              textAlign: TextAlign.end,
              style: soluk,
            ),
          ),
          for (final bolum in _sablon.bolumler) ...[
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: renkler.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                bolum.ad,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            for (final ders in bolum.dersler)
              _dersGirisi(
                _girdiler[ders.kimlik]!,
                // Tek dersli bölümde ad zaten başlıkta yazıyor.
                adiGoster: ders.ad != bolum.ad,
              ),
          ],
        ],
      ),
    );
  }

  Widget _dersGirisi(_DersGirdisi girdi, {required bool adiGoster}) {
    final renkler = Theme.of(context).colorScheme;
    final hata = girdi.hata;

    Widget kutu(String tur, TextEditingController denetci, {FocusNode? odak}) {
      final kenar = hata == null
          ? null
          : OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: renkler.error),
            );
      return Semantics(
        // Ekran okuyucu hangi dersin hangi kutusu olduğunu söylesin.
        label: '${girdi.ders.ad} $tur sayısı',
        child: TextField(
          key: ValueKey('${girdi.ders.kimlik}_$tur'),
          controller: denetci,
          focusNode: odak,
          onChanged: _tazele,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          textAlign: TextAlign.center,
          // Yalnızca rakam: eksi, virgül ve harf yazılamaz.
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          decoration: InputDecoration(
            hintText: '0',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            enabledBorder: kenar,
            focusedBorder: kenar,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DersSatiri(
            ders: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (adiGoster)
                  Text(
                    girdi.ders.ad,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                Text(
                  '${girdi.ders.soruSayisi} soru',
                  style: TextStyle(color: renkler.onSurfaceVariant),
                ),
              ],
            ),
            dogru: kutu('doğru', girdi.dogru, odak: girdi.odak),
            yanlis: kutu('yanlış', girdi.yanlis),
            net: Text(
              hata != null ? '—' : _netMetni([girdi]),
              key: ValueKey('${girdi.ders.kimlik}_net'),
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          if (hata != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 8),
              child: Text(
                hata,
                style: TextStyle(
                  color: renkler.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Toplam sonuç ve düğmeler.
  Widget _toplam() {
    final renkler = Theme.of(context).colorScheme;
    return Card(
      color: renkler.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 16,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Toplam ${netBirimi(_sablon)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  _dersHatasiVar ? '—' : _netMetni(_girdiler.values),
                  key: const ValueKey('toplam'),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${_sablon.soruSayisi} soru',
                  style: TextStyle(color: renkler.onSurfaceVariant),
                ),
                if (_denendi && _sonucEksik)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'En az bir dersin sonucunu gir.',
                      style: TextStyle(
                        color: renkler.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  // maybePop: geri tuşu gibi davranır, gerekirse onay sorar.
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Vazgeç'),
                ),
                FilledButton.icon(
                  // Kayıt sürerken ikinci dokunuş aynı denemeyi iki kez
                  // eklemesin.
                  onPressed: _kaydediliyor ? null : _kaydet,
                  icon: const Icon(Icons.check),
                  label: Text(
                    _duzenlenen == null
                        ? 'Denemeyi kaydet'
                        : 'Değişiklikleri kaydet',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _netMetni(Iterable<_DersGirdisi> girdiler) => netYaz(
    netHesapla(
      girdiler.map((girdi) => girdi.sonuc),
      yanlisKurali: _sablon.yanlisKurali,
    ),
  );
}

/// Başlıklı kart.
class _Kart extends StatelessWidget {
  const _Kart({required this.baslik, required this.icerik});

  final String baslik;
  final Widget icerik;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              baslik,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            icerik,
          ],
        ),
      ),
    );
  }
}

/// Başlık satırı ile ders satırlarının sütunları aynı hizada dursun diye
/// genişlikler tek yerde tutulur.
class _DersSatiri extends StatelessWidget {
  const _DersSatiri({
    required this.ders,
    required this.dogru,
    required this.yanlis,
    required this.net,
  });

  final Widget ders, dogru, yanlis, net;

  @override
  Widget build(BuildContext context) {
    // Telefonda sütunlar daralır ki ders adına yer kalsın.
    final genis = MediaQuery.sizeOf(context).width >= 640;
    final kutuEni = genis ? 96.0 : 56.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        spacing: genis ? 12 : 6,
        children: [
          Expanded(child: ders),
          SizedBox(width: kutuEni, child: dogru),
          SizedBox(width: kutuEni, child: yanlis),
          SizedBox(width: genis ? 80 : 54, child: net),
        ],
      ),
    );
  }
}
