import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../bilesenler/baslikli_kart.dart';
import '../bilesenler/bicim.dart';
import '../bilesenler/islemler.dart';
import '../bilesenler/sayfa.dart';
import '../bilesenler/secim.dart';
import '../bilesenler/sekme_uyarisi.dart';
import '../modeller/sinav_sablonu.dart';
import '../veri/depo.dart';
import '../veri/kimlik.dart';

/// Formdaki tek bir ders satırı.
class _DersGirdisi {
  _DersGirdisi.bos() : this._(yeniKimlik(), '', '', '');

  _DersGirdisi.kayitli(Ders ders, Bolum bolum)
    : this._(
        ders.kimlik,
        ders.ad,
        '${ders.soruSayisi}',
        // Bölümü olmayan ders kendi adıyla tek başına bir bölümdür.
        bolum.dersler.length == 1 && bolum.ad == ders.ad ? '' : bolum.ad,
      );

  _DersGirdisi._(this.kimlik, String ad, String soru, String bolum)
    : ad = TextEditingController(text: ad),
      soru = TextEditingController(text: soru),
      bolum = TextEditingController(text: bolum);

  /// Satır eklenirken rastgele verilir; ad veya sıra değişse de aynı kalır.
  final String kimlik;
  final TextEditingController ad, soru, bolum;
  final adOdagi = FocusNode();
  final soruOdagi = FocusNode();

  /// Boş kutu 0 sayılır.
  int get soruSayisi => int.tryParse(soru.text) ?? 0;

  Ders get ders => Ders(kimlik, ad.text.trim(), soruSayisi);

  void kapat() {
    ad.dispose();
    soru.dispose();
    bolum.dispose();
    adOdagi.dispose();
    soruOdagi.dispose();
  }
}

/// Kullanıcının kendi sınavını eklediği veya [duzenlenen] sınavını
/// değiştirdiği form.
class KendiSinaviniEkleEkrani extends StatefulWidget {
  const KendiSinaviniEkleEkrani({super.key, this.duzenlenen});

  /// Verilmezse yeni sınav eklenir.
  final SinavSablonu? duzenlenen;

  @override
  State<KendiSinaviniEkleEkrani> createState() =>
      _KendiSinaviniEkleEkraniState();
}

class _KendiSinaviniEkleEkraniState extends State<KendiSinaviniEkleEkrani> {
  late final SinavSablonu? _duzenlenen = widget.duzenlenen;
  late final String _kimlik = _duzenlenen?.kimlik ?? yeniKimlik();

  late final _ad = TextEditingController(text: _duzenlenen?.ad);
  final _adOdagi = FocusNode();
  late int _kural = _duzenlenen?.yanlisKurali ?? 4;
  late final List<_DersGirdisi> _dersler = [
    if (_duzenlenen == null)
      _DersGirdisi.bos()
    else
      for (final bolum in _duzenlenen.bolumler)
        for (final ders in bolum.dersler) _DersGirdisi.kayitli(ders, bolum),
  ];

  /// Formun açıldığı andaki hali; değişiklik var mı diye bakılır.
  late final List<Object> _ilkHal;

  /// Kaydet'e en az bir kez basıldı mı? Boş alan uyarıları ondan önce çıkmaz.
  bool _denendi = false;
  bool _kaydediliyor = false;

  List<Object> _hal() => [
    _ad.text,
    _kural,
    for (final ders in _dersler) ...[
      ders.kimlik,
      ders.ad.text,
      ders.soru.text,
      ders.bolum.text,
    ],
  ];

  bool get _degisti => !listEquals(_ilkHal, _hal());

  @override
  void initState() {
    super.initState();
    _ilkHal = _hal();
  }

  @override
  void dispose() {
    sekmeUyarisiniAyarla(acik: false);
    _ad.dispose();
    _adOdagi.dispose();
    for (final ders in _dersler) {
      ders.kapat();
    }
    super.dispose();
  }

  /// Her değişiklikte hataları, toplamı ve çıkış uyarısını tazeler.
  void _tazele([String? _]) {
    setState(() {});
    sekmeUyarisiniAyarla(acik: _degisti);
  }

  // ---- Hatalar ----

  String? get _adHatasi {
    final ad = adAnahtari(_ad.text);
    if (ad.isEmpty) return _denendi ? 'Sınav adını gir.' : null;
    final ayniAdli = DepoKapsami.oku(context).butunSinavlar
        .any((sinav) => sinav.kimlik != _kimlik && adAnahtari(sinav.ad) == ad);
    return ayniAdli ? 'Bu adda bir sınav zaten var.' : null;
  }

  String? _dersAdiHatasi(_DersGirdisi girdi) {
    final ad = adAnahtari(girdi.ad.text);
    if (ad.isEmpty) return _denendi ? 'Ders adını gir.' : null;
    // Uyarı aynı adlı derslerin ilkinde değil, sonrakilerde çıkar.
    final ayniAdli = _dersler
        .takeWhile((onceki) => onceki != girdi)
        .any((onceki) => adAnahtari(onceki.ad.text) == ad);
    return ayniAdli ? 'Bu ders zaten var.' : null;
  }

  String? _soruHatasi(_DersGirdisi girdi) {
    // Boş kutu ilk denemeye kadar hata değildir; yazılan 0 hemen hatadır.
    if (girdi.soruSayisi >= 1 || (girdi.soru.text.isEmpty && !_denendi)) {
      return null;
    }
    return 'En az 1 soru.';
  }

  // ---- Dersler ----

  void _dersEkle() {
    final yeni = _DersGirdisi.bos();
    _dersler.add(yeni);
    _tazele();
    yeni.adOdagi.requestFocus();
  }

  void _dersSil(_DersGirdisi girdi) {
    _dersler.remove(girdi);
    _tazele();
    // Kutuları bu çizimde hâlâ ekranda; ekrandan kalkınca kapatılır.
    WidgetsBinding.instance.addPostFrameCallback((_) => girdi.kapat());
  }

  void _dersTasi(int sira, int yon) {
    _dersler.insert(sira + yon, _dersler.removeAt(sira));
    _tazele();
  }

  Future<void> _kaydet() async {
    setState(() => _denendi = true);

    // Sorun varsa ilk sorunlu kutuya git; hata metinleri ekranda görünür.
    if (_adHatasi != null) return _adOdagi.requestFocus();
    for (final girdi in _dersler) {
      if (_dersAdiHatasi(girdi) != null) return girdi.adOdagi.requestFocus();
      if (_soruHatasi(girdi) != null) return girdi.soruOdagi.requestFocus();
    }

    final depo = DepoKapsami.oku(context);
    final mesajlar = ScaffoldMessenger.of(context);
    final sinav = SinavSablonu(
      kimlik: _kimlik,
      ad: _ad.text.trim(),
      yanlisKurali: _kural,
      bolumler: bolumlereTopla([
        for (final girdi in _dersler)
          (ders: girdi.ders, bolum: girdi.bolum.text),
      ]),
    );
    setState(() => _kaydediliyor = true);
    final kaydedildi = await islemiDene(
      () => depo.sinavKaydet(sinav),
      mesajlar,
      'Sınav kaydedilemedi. Tekrar dene.',
    );
    if (!mounted) return;
    if (!kaydedildi) {
      // Form açık kalır; girilenler kaybolmaz.
      setState(() => _kaydediliyor = false);
      return;
    }
    // İlk açılışta yeni sınav listede işaretli görünür; mesaj yalnızca
    // "Devam et" düğmesini örterdi.
    if (!depo.ilkAcilis) {
      mesajlar.showSnackBar(
        SnackBar(
          content: Text(
            _duzenlenen == null ? '${sinav.ad} eklendi.' : 'Sınav güncellendi.',
          ),
        ),
      );
    }
    Navigator.pop(context);
  }

  // ---- Görünüm ----

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_degisti && !_kaydediliyor,
      onPopInvokedWithResult: (kapandi, _) {
        // Kayıt sürerken çıkış sorulmaz; bitince form kendiliğinden kapanır.
        if (kapandi || _kaydediliyor) return;
        formdanCikisiSor(context, yeniKayit: _duzenlenen == null);
      },
      child: Scaffold(
        // Geri düğmesini AppBar kendiliğinden ekler.
        appBar: AppBar(),
        body: Sayfa(
          baslik: _duzenlenen == null
              ? 'Kendi sınavını ekle'
              : 'Sınavı düzenle',
          aciklama: _duzenlenen == null
              ? 'Sınavın derslerini ve sonuçların nasıl hesaplanacağını '
                    'belirle.'
              : 'Değişiklikler yeni denemelerde geçerli olur. Kayıtlı '
                    'denemelerin dersleri ve netleri değişmez.',
          icerik: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [_bilgiler(), _dersKarti(), _toplam()],
          ),
        ),
      ),
    );
  }

  /// Sınavın adı ve yanlış kuralı.
  Widget _bilgiler() {
    final renkler = Theme.of(context).colorScheme;
    return BaslikliKart(
      baslik: 'Sınav bilgileri',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('sinav_adi'),
            controller: _ad,
            focusNode: _adOdagi,
            onChanged: _tazele,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            textInputAction: TextInputAction.next,
            // Kural düğmeleri atlanır; onlara geçseydi ikinci Enter kuralı fark
            // ettirmeden değiştirirdi.
            onEditingComplete: _dersler.first.adOdagi.requestFocus,
            decoration: InputDecoration(
              labelText: 'Sınav adı',
              hintText: 'Örn. Matematik tarama',
              errorText: _adHatasi,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Yanlış kuralı',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Secim(
            secenekler: const {0: 'Götürmez', 3: '3 yanlış', 4: '4 yanlış'},
            secili: _kural,
            secildi: (kural) {
              _kural = kural;
              _tazele();
            },
          ),
          const SizedBox(height: 8),
          Text(
            '${kuralYaz(_kural)}.',
            style: TextStyle(color: renkler.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _dersKarti() {
    return BaslikliKart(
      baslik: 'Dersler',
      aciklama:
          'Bölüm isteğe bağlı. Aynı bölüm adını yazdığın dersler birlikte '
          'gösterilir.',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          for (final (sira, girdi) in _dersler.indexed)
            // Anahtar sayesinde sıra değişince kutular dersleriyle taşınır.
            KeyedSubtree(
              key: ValueKey(girdi.kimlik),
              child: _dersSatiri(sira, girdi),
            ),
          OutlinedButton.icon(
            onPressed: _dersEkle,
            icon: const Icon(Icons.add),
            label: const Text('Ders ekle'),
          ),
        ],
      ),
    );
  }

  Widget _dersSatiri(int sira, _DersGirdisi girdi) {
    final renkler = Theme.of(context).colorScheme;
    final adSiniri = [LengthLimitingTextInputFormatter(60)];
    final sonDers = sira == _dersler.length - 1;

    final ad = TextField(
      controller: girdi.ad,
      focusNode: girdi.adOdagi,
      onChanged: _tazele,
      inputFormatters: adSiniri,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'Ders adı',
        errorText: _dersAdiHatasi(girdi),
      ),
    );
    final soru = SizedBox(
      width: 104,
      child: TextField(
        controller: girdi.soru,
        focusNode: girdi.soruOdagi,
        onChanged: _tazele,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        // Yalnızca rakam. Deneme formundaki kutular da üç haneli.
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: InputDecoration(
          labelText: 'Soru',
          errorText: _soruHatasi(girdi),
          errorMaxLines: 2,
        ),
      ),
    );
    final bolum = TextField(
      controller: girdi.bolum,
      onChanged: _tazele,
      inputFormatters: adSiniri,
      // Sonraki dersin adına geçilir; aradaki düğmeler atlanır.
      textInputAction: sonDers ? TextInputAction.done : TextInputAction.next,
      onEditingComplete: sonDers
          ? null
          : _dersler[sira + 1].adOdagi.requestFocus,
      decoration: const InputDecoration(labelText: 'Bölüm (isteğe bağlı)'),
    );

    Widget dugme(IconData simge, String ipucu, VoidCallback? basildi) =>
        IconButton(
          onPressed: basildi,
          // Ekran okuyucu hangi dersin düğmesi olduğunu söylesin.
          tooltip: '${sira + 1}. dersi $ipucu',
          icon: Icon(simge, size: 20),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      decoration: BoxDecoration(
        color: renkler.surfaceContainerLow,
        border: Border.all(color: renkler.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ders ${sira + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              dugme(
                Icons.arrow_upward,
                'yukarı taşı',
                sira == 0 ? null : () => _dersTasi(sira, -1),
              ),
              dugme(
                Icons.arrow_downward,
                'aşağı taşı',
                sonDers ? null : () => _dersTasi(sira, 1),
              ),
              // Son ders silinemez; sınavda en az bir ders olmalı.
              dugme(
                Icons.delete_outline,
                'sil',
                _dersler.length == 1 ? null : () => _dersSil(girdi),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (_, sinirlar) {
              final genis = sinirlar.maxWidth >= 560;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Expanded(child: ad),
                      soru,
                      if (genis) Expanded(child: bolum),
                    ],
                  ),
                  // Telefonda bölüm alta iner.
                  if (!genis) bolum,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /// Toplam soru sayısı ve düğmeler.
  Widget _toplam() {
    final renkler = Theme.of(context).colorScheme;
    final soru = _dersler.fold(0, (toplam, ders) => toplam + ders.soruSayisi);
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
            Text(
              '${_dersler.length} ders · $soru soru',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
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
                  // Kayıt sürerken ikinci dokunuş sınavı iki kez kaydetmesin.
                  onPressed: _kaydediliyor ? null : _kaydet,
                  icon: const Icon(Icons.check),
                  label: Text(
                    _duzenlenen == null
                        ? 'Sınavı kaydet'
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
}
