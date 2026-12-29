import 'dart:js_interop';

import 'package:web/web.dart' as web;

final _dinleyici = ((web.Event olay) => olay.preventDefault()).toJS;

/// Açıkken sekme kapatılır veya sayfa yenilenirse tarayıcı kendi "çıkmak
/// istiyor musun?" uyarısını gösterir. Uyarının metnini tarayıcı belirler.
void sekmeUyarisiniAyarla({required bool acik}) {
  // Aynı dinleyiciyi ikinci kez eklemek etkisizdir; sayı tutmak gerekmez.
  if (acik) {
    web.window.addEventListener('beforeunload', _dinleyici);
  } else {
    web.window.removeEventListener('beforeunload', _dinleyici);
  }
}
