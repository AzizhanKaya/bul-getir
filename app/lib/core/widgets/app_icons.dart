import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart' show IconData;

import 'glyph_icon.dart';

/// Uygulamanın tek ikon sözlüğü. Tüm ekranlar ikonu buradan alır; böylece
/// her ikon SF Symbols çizgisinde (CupertinoIcons) ve aynı ağırlıkta kalır.
/// Material `Icons.*` kullanılmaz.
class AppIcons {
  AppIcons._();

  // Gezinme ve sekmeler
  static const IconData lostTab = CupertinoIcons.search;
  static const IconData foundTab = CupertinoIcons.archivebox;
  static const IconData foundTabFill = CupertinoIcons.archivebox_fill;
  static const IconData profileTab = CupertinoIcons.person_crop_circle;
  static const IconData profileTabFill = CupertinoIcons.person_crop_circle_fill;
  static const IconData back = CupertinoIcons.back;
  static const IconData forward = CupertinoIcons.chevron_forward;
  static const IconData close = CupertinoIcons.xmark;
  static const IconData closeCircle = CupertinoIcons.xmark_circle_fill;
  static const IconData more = CupertinoIcons.ellipsis_circle;
  static const IconData ellipsis = CupertinoIcons.ellipsis;

  // Eylemler
  static const IconData add = CupertinoIcons.add;
  static const IconData addCircle = CupertinoIcons.add_circled_solid;
  static const IconData search = CupertinoIcons.search;
  static const IconData filter = CupertinoIcons.slider_horizontal_3;
  static const IconData map = CupertinoIcons.map;
  static const IconData mapFill = CupertinoIcons.map_fill;
  static const IconData bell = CupertinoIcons.bell;
  static const IconData bellFill = CupertinoIcons.bell_fill;
  static const IconData share = CupertinoIcons.share;
  static const IconData edit = CupertinoIcons.pencil;
  static const IconData delete = CupertinoIcons.trash;
  static const IconData favorite = CupertinoIcons.heart;
  static const IconData favoriteFill = CupertinoIcons.heart_fill;
  static const IconData report = CupertinoIcons.flag;
  static const IconData send = CupertinoIcons.arrow_up_circle_fill;
  static const IconData copy = CupertinoIcons.doc_on_doc;
  static const IconData refresh = CupertinoIcons.arrow_clockwise;
  static const IconData undo = CupertinoIcons.arrow_uturn_left;
  static const IconData check = CupertinoIcons.checkmark;
  static const IconData checkCircle = CupertinoIcons.checkmark_circle_fill;
  static const IconData reopen = CupertinoIcons.arrow_counterclockwise;
  static const IconData signOut = CupertinoIcons.square_arrow_right;

  // İlan
  static const IconData lost = CupertinoIcons.search;
  static const IconData found = CupertinoIcons.archivebox_fill;
  static const IconData resolved = CupertinoIcons.checkmark_seal_fill;
  static const IconData match = CupertinoIcons.arrow_right_arrow_left;
  static const IconData place = CupertinoIcons.placemark;
  static const IconData placeFill = CupertinoIcons.placemark_fill;
  static const IconData myLocation = CupertinoIcons.location_fill;
  static const IconData campus = CupertinoIcons.building_2_fill;
  static const IconData date = CupertinoIcons.calendar;
  static const IconData time = CupertinoIcons.clock;
  static const IconData camera = CupertinoIcons.camera;
  static const IconData cameraFill = CupertinoIcons.camera_fill;
  static const IconData photo = CupertinoIcons.photo;
  static const IconData photoStack = CupertinoIcons.photo_on_rectangle;
  static const IconData draft = CupertinoIcons.doc_text;
  static const IconData pending = CupertinoIcons.cloud_upload;
  static const IconData offline = CupertinoIcons.wifi_slash;
  static const IconData list = CupertinoIcons.list_bullet;
  static const IconData keyword = CupertinoIcons.textformat_abc;
  static const IconData error = CupertinoIcons.exclamationmark_circle_fill;

  // İletişim
  static const IconData chat = CupertinoIcons.chat_bubble_2;
  static const IconData chatFill = CupertinoIcons.chat_bubble_2_fill;
  static const IconData message = CupertinoIcons.chat_bubble_text;
  static const IconData shield = CupertinoIcons.lock_shield;
  static const IconData person = CupertinoIcons.person;
  static const IconData mail = CupertinoIcons.envelope;
  static const IconData password = CupertinoIcons.lock;
  static const IconData eye = CupertinoIcons.eye;
  static const IconData eyeSlash = CupertinoIcons.eye_slash;

  // QR etiket
  static const IconData qr = CupertinoIcons.qrcode;
  static const IconData qrScan = CupertinoIcons.qrcode_viewfinder;
  static const IconData tag = CupertinoIcons.tag;
  static const IconData torch = CupertinoIcons.lightbulb;
  static const IconData torchOn = CupertinoIcons.lightbulb_fill;
  static const IconData keyboard = CupertinoIcons.keyboard;
  static const IconData noCamera = CupertinoIcons.camera_rotate;
  static const IconData paste = CupertinoIcons.doc_on_clipboard;
  static const IconData paused = CupertinoIcons.pause_circle;

  /// Türü bilinmeyen ilan (sohbet konusu).
  static const IconData listing = CupertinoIcons.archivebox;

  // Profil ve ayarlar
  static const IconData myItems = CupertinoIcons.square_list;
  static const IconData drafts = CupertinoIcons.doc_text;
  static const IconData settings = CupertinoIcons.gear;
  static const IconData appearance = CupertinoIcons.circle_lefthalf_fill;
  static const IconData info = CupertinoIcons.info_circle;
  static const IconData course = CupertinoIcons.book;
  static const IconData code = CupertinoIcons.chevron_left_slash_chevron_right;
  static const IconData warning = CupertinoIcons.exclamationmark_triangle_fill;

  // Profil satırlarındaki renkli kareler için dolu glifler, onay ve kaydırma
  static const IconData draftsFill = CupertinoIcons.doc_text_fill;
  static const IconData settingsFill = CupertinoIcons.gear_alt_fill;
  static const IconData unchecked = CupertinoIcons.circle;
  static const IconData unfavorite = CupertinoIcons.heart_slash;
}

/// Kategori ve eşya ikonları (özel glifler dahil).
class ItemGlyphs {
  ItemGlyphs._();

  static const electronics = AppGlyph.icon(CupertinoIcons.headphones);
  static const wallet = AppGlyph.custom(CustomGlyph.wallet);
  static const card = AppGlyph.icon(CupertinoIcons.person_crop_rectangle);
  static const keys = AppGlyph.custom(CustomGlyph.key);
  static const clothing = AppGlyph.custom(CustomGlyph.tshirt);
  static const bag = AppGlyph.custom(CustomGlyph.backpack);
  static const books = AppGlyph.icon(CupertinoIcons.book);
  static const accessory = AppGlyph.icon(CupertinoIcons.eyeglasses);
  static const other = AppGlyph.icon(CupertinoIcons.cube_box);

  static const umbrella = AppGlyph.icon(CupertinoIcons.umbrella);
  static const phone = AppGlyph.icon(CupertinoIcons.device_phone_portrait);
  static const laptop = AppGlyph.icon(CupertinoIcons.device_laptop);
  static const charger = AppGlyph.icon(CupertinoIcons.bolt);
  static const creditCard = AppGlyph.icon(CupertinoIcons.creditcard);
  static const watch = AppGlyph.icon(CupertinoIcons.time);
  static const pen = AppGlyph.icon(CupertinoIcons.pencil);
  static const bike = AppGlyph.icon(CupertinoIcons.car_detailed);
  static const bottle = AppGlyph.icon(CupertinoIcons.drop);
  static const glasses = AppGlyph.icon(CupertinoIcons.eyeglasses);
  static const jewelry = AppGlyph.icon(CupertinoIcons.suit_diamond);
}
