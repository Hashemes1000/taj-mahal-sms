import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PosterStyle {
  const _PosterStyle(this.name, this.colors, this.accent, this.text, this.layout);
  final String name;
  final List<Color> colors;
  final Color accent;
  final Color text;
  final int layout;
}

class PropertyPhotoCollage extends StatelessWidget {
  const PropertyPhotoCollage({
    super.key,
    required this.photos,
    required this.layout,
  });

  final List<Widget> photos;
  final int layout;

  Widget _tile(int index, {double? height}) => SizedBox(
    height: height,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: photos[index],
    ),
  );

  Widget _thumbs(List<int> indexes, {int columns = 3, double height = 62}) {
    if (indexes.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 5.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: indexes.map((index) => SizedBox(
          width: width,
          height: height,
          child: _tile(index),
        )).toList(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return const SizedBox(
        height: 220,
        child: ColoredBox(
          color: Color(0x22000000),
          child: Icon(Icons.home_work_outlined, size: 62),
        ),
      );
    }
    final count = photos.length;
    final compact = count > 6;
    Widget hero(int index, double height) => SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: photos[index],
      ),
    );
    Widget layoutBody;
    switch (layout) {
      case 1:
        layoutBody = _thumbs(List.generate(count, (i) => i), columns: 3, height: compact ? 54 : 76);
        break;
      case 2:
        if (count == 1) {
          layoutBody = hero(0, 210);
        } else {
          layoutBody = Column(children: [
            SizedBox(
              height: compact ? 145 : 180,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(flex: 3, child: _tile(0)),
                const SizedBox(width: 5),
                Expanded(flex: 2, child: Column(children: [
                  Expanded(child: _tile(1)),
                  if (count > 2) ...[
                    const SizedBox(height: 5),
                    Expanded(child: _tile(2)),
                  ],
                ])),
              ]),
            ),
            if (count > 3) ...[
              const SizedBox(height: 5),
              _thumbs(List.generate(count - 3, (i) => i + 3), columns: 3, height: compact ? 42 : 58),
            ],
          ]);
        }
        break;
      case 3:
        layoutBody = _thumbs(List.generate(count, (i) => i), columns: 3, height: compact ? 50 : 70);
        break;
      case 4:
        if (count == 1) {
          layoutBody = hero(0, 210);
        } else {
          layoutBody = Column(children: [
            SizedBox(
              height: compact ? 125 : 145,
              child: Row(children: [
                Expanded(child: _tile(0)),
                const SizedBox(width: 5),
                Expanded(child: _tile(1)),
              ]),
            ),
            if (count > 2) ...[
              const SizedBox(height: 5),
              _thumbs(List.generate(count - 2, (i) => i + 2), columns: 3, height: compact ? 42 : 58),
            ],
          ]);
        }
        break;
      case 5:
        layoutBody = Column(children: [
          hero(0, compact ? 180 : 245),
          if (count > 1) ...[
            const SizedBox(height: 5),
            _thumbs(List.generate(count - 1, (i) => i + 1), columns: 4, height: compact ? 42 : 54),
          ],
        ]);
        break;
      default:
        layoutBody = Column(children: [
          hero(0, compact ? 175 : 250),
          if (count > 1) ...[
            const SizedBox(height: 5),
            _thumbs(List.generate(count - 1, (i) => i + 1), columns: 3, height: compact ? 42 : 58),
          ],
        ]);
    }
    return KeyedSubtree(
      key: ValueKey('collage-layout-$layout'),
      child: layoutBody,
    );
  }
}

class PosterMakerPage extends StatefulWidget {
  const PosterMakerPage({super.key});

  @override
  State<PosterMakerPage> createState() => _PosterMakerPageState();
}

class _PosterMakerPageState extends State<PosterMakerPage> {
  final _captureKey = GlobalKey();
  final _adText = TextEditingController();
  final _picker = ImagePicker();
  final _area = TextEditingController();
  final _rooms = TextEditingController();
  final _floor = TextEditingController();
  final _price = TextEditingController();
  final _location = TextEditingController();
  final _features = TextEditingController();
  final List<File> _photos = [];
  int _style = 0;
  int _collage = 0;
  int _design = 0;
  static const _designs = ['کلاسیک متوازن', 'تیتر بزرگ', 'مجله‌ای دو ستونه', 'قاب لوکس', 'قطری مدرن', 'نشان اختصاصی', 'شبکه منظم', 'مینیمال خلوت', 'VIP تشریفاتی', 'مجله معماری'];
  static const _collages = ['عکس اصلی بزرگ', 'شبکه‌ای منظم', 'مجله‌ای نامتقارن', 'سه‌تایی افقی', 'قاب دو ستونه', 'عکس اصلی و دو فرعی'];
  bool _busy = false;
  String? _savedPath;
  bool _restoringDraft = true;
  static const _draftKey = 'taj_mahal_studio_poster_draft';

  @override
  void initState() {
    super.initState();
    for (final controller in [_adText, _area, _rooms, _floor, _price, _location, _features]) {
      controller.addListener(_saveDraft);
    }
    _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (!mounted) return;
        setState(() {
          _adText.text = data['adText']?.toString() ?? '';
          _area.text = data['area']?.toString() ?? '';
          _rooms.text = data['rooms']?.toString() ?? '';
          _floor.text = data['floor']?.toString() ?? '';
          _price.text = data['price']?.toString() ?? '';
          _location.text = data['location']?.toString() ?? '';
          _features.text = data['features']?.toString() ?? '';
          final style = (data['style'] as num?)?.toInt() ?? 0;
          final collage = (data['collage'] as num?)?.toInt() ?? 0;
          final design = (data['design'] as num?)?.toInt() ?? 0;
          _style = style >= 0 && style < _styles.length ? style : 0;
          _collage = collage >= 0 && collage < _collages.length ? collage : 0;
          _design = design >= 0 && design < _designs.length ? design : 0;
          _photos
            ..clear()
            ..addAll((data['photos'] as List<dynamic>? ?? const [])
                .map((path) => File(path.toString()))
                .where((file) => file.existsSync())
                .take(10));
        });
      }
    } catch (_) {
      // A damaged draft must never prevent the poster editor from opening.
    } finally {
      _restoringDraft = false;
    }
  }

  Future<void> _saveDraft() async {
    if (_restoringDraft) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonEncode({
        'adText': _adText.text,
        'area': _area.text,
        'rooms': _rooms.text,
        'floor': _floor.text,
        'price': _price.text,
        'location': _location.text,
        'features': _features.text,
        'style': _style,
        'collage': _collage,
        'design': _design,
        'photos': _photos.map((file) => file.path).toList(),
      }));
    } catch (_) {
      // Draft saving is best-effort; editing and exporting remain available.
    }
  }

  static const _styles = <_PosterStyle>[
    _PosterStyle('تیفانی', [Color(0xFF0F6658), Color(0xFF42B7A0)], Color(0xFFB9F0E4), Colors.white, 0),
    _PosterStyle('زغالی', [Color(0xFF171B20), Color(0xFF46515D)], Color(0xFFB7C0C9), Colors.white, 1),
    _PosterStyle('روشن', [Color(0xFFF4F1E9), Color(0xFFDCD6C8)], Color(0xFF9B8764), Color(0xFF26332F), 2),
    _PosterStyle('طلایی لوکس و VIP', [Color(0xFF332719), Color(0xFF9B7538)], Color(0xFFE7C77E), Color(0xFFFFF8E8), 3),
    _PosterStyle('مشکی و طلایی', [Color(0xFF080808), Color(0xFF29231A)], Color(0xFFD6AD57), Color(0xFFFFF4D8), 4),
    _PosterStyle('سفید و طلایی کلاسیک', [Color(0xFFFFFEFA), Color(0xFFECE4D4)], Color(0xFFB18B4D), Color(0xFF352C20), 5),
    _PosterStyle('سرمه‌ای و نقره‌ای', [Color(0xFF101D35), Color(0xFF344966)], Color(0xFFC6D2E0), Colors.white, 6),
    _PosterStyle('سبز زمردی', [Color(0xFF073F35), Color(0xFF16745D)], Color(0xFFB7D9A7), Colors.white, 7),
    _PosterStyle('مینیمال مدرن', [Color(0xFFF7F8F7), Color(0xFFE8ECEA)], Color(0xFF315D53), Color(0xFF1E2A26), 8),
    _PosterStyle('مجله‌ای لاکچری', [Color(0xFFEEE8DC), Color(0xFFD8CBB7)], Color(0xFF806443), Color(0xFF29251F), 9),
    _PosterStyle('زمردی و طلایی', [Color(0xFF063D32), Color(0xFF146B50)], Color(0xFFD9B86C), Colors.white, 7),
    _PosterStyle('زرشکی و شامپاینی', [Color(0xFF4A1728), Color(0xFF7C3547)], Color(0xFFE9D3AE), Colors.white, 3),
    _PosterStyle('ذغالی و مسی', [Color(0xFF202326), Color(0xFF45403B)], Color(0xFFD18A5A), Colors.white, 4),
    _PosterStyle('تیفانی روشن', [Color(0xFFE4F8F3), Color(0xFFB5E5D9)], Color(0xFF167C68), Color(0xFF173B34), 0),
    _PosterStyle('آبی کبالت', [Color(0xFF102E68), Color(0xFF315CA8)], Color(0xFFE8C96C), Colors.white, 6),
    _PosterStyle('بژ و خاکی', [Color(0xFFF0E6D6), Color(0xFFD4C1A5)], Color(0xFF80684B), Color(0xFF332B22), 2),
    _PosterStyle('سبز جنگلی و عاجی', [Color(0xFF183D32), Color(0xFF456B58)], Color(0xFFF1EAD9), Colors.white, 7),
    _PosterStyle('یاسی ملایم', [Color(0xFFE8E1F0), Color(0xFFCFC1E0)], Color(0xFF725A91), Color(0xFF30263C), 8),
    _PosterStyle('آبی ساحلی', [Color(0xFFE5F0F5), Color(0xFFB9D2DF)], Color(0xFF32657B), Color(0xFF1E3540), 5),
    _PosterStyle('خاکستری و زرد', [Color(0xFF292D32), Color(0xFF515961)], Color(0xFFE7C85E), Colors.white, 1),
    _PosterStyle('رزگلد', [Color(0xFF4C3433), Color(0xFF8A625D)], Color(0xFFE7B7A9), Colors.white, 3),
  ];

  _PosterStyle get _current => _styles[_style];

  @override
  void dispose() {
    _adText.dispose();
    _area.dispose();
    _rooms.dispose();
    _floor.dispose();
    _price.dispose();
    _location.dispose();
    _features.dispose();
    super.dispose();
  }


  String _normalizeDigits(String value) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < 10; i++) {
      value = value.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
    }
    return value.replaceAll('ي', 'ی').replaceAll('ك', 'ک');
  }

  void _extractAdDetails() {
    final text = _normalizeDigits(_adText.text);
    final found = <String>[];
    void fill(TextEditingController controller, RegExp pattern, String label) {
      final match = pattern.firstMatch(text);
      if (controller.text.trim().isEmpty && match != null) {
        controller.text = match.group(1)!.trim();
        found.add(label);
      }
    }
    fill(_area, RegExp(r'(\d{2,3})\s*متر'), 'متراژ');
    fill(_rooms, RegExp(r'(\d)\s*خواب'), 'تعداد خواب');
    fill(_floor, RegExp(r'طبقه\s*(\d{1,2})'), 'طبقه');
    if (_price.text.trim().isEmpty) {
      final priceMatch = RegExp(r'قیمت\s*[:：]?\s*([\d.,،]+(?:\s*(?:میلیارد|میلیون))?(?:\s*تومان)?)').firstMatch(text)
          ?? RegExp(r'فروش\s*[:：]?\s*([\d.,،]+\s*(?:میلیارد|میلیون|تومان))').firstMatch(text);
      if (priceMatch != null) {
        _price.text = priceMatch.group(1)!.trim();
        found.add('قیمت');
      }
    }
    fill(_location, RegExp(r'(?:واقع در|محدوده|لوکیشن)\s*[:：]?\s*([^،؛\n.]+)'), 'محدوده');
    if (_features.text.trim().isEmpty) {
      const terms = ['فول امکانات', 'بازسازی کامل', 'غرق نور', 'تک واحدی', 'پارکینگ', 'آسانسور', 'انباری', 'بالکن'];
      final matches = terms.where((term) => text.contains(term)).toList();
      if (matches.isNotEmpty) {
        _features.text = matches.join('، ');
        found.add('امکانات');
      }
    }
    setState(() => _savedPath = null);
    _message(found.isEmpty
        ? 'مشخصات قابل تشخیص پیدا نشد یا فیلدها از قبل تکمیل هستند؛ لطفاً دستی وارد کنید.'
        : 'استخراج اولیه انجام شد: ' + found.join('، ') + '. لطفاً اطلاعات را بررسی کنید.');
  }

  Future<void> _pickPhotos() async {
    try {
      final picked = await _picker.pickMultiImage(
        imageQuality: 92,
        maxWidth: 2400,
      );
      if (!mounted || picked.isEmpty) return;
      setState(() {
        final known = _photos.map((photo) => photo.path).toSet();
        for (final item in picked) {
          if (_photos.length >= 10) break;
          if (!known.contains(item.path)) _photos.add(File(item.path));
        }
        _savedPath = null;
      });
      _saveDraft();
      if (_photos.length >= 10 && picked.length + _photos.length > 10) {
        _message('حداکثر ۱۰ عکس در هر پوستر قابل استفاده است.');
      }
    } catch (error) {
      _message('انتخاب عکس انجام نشد: $error');
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
      _savedPath = null;
    });
    _saveDraft();
  }

  void _reorderPhotos(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex--;
      final photo = _photos.removeAt(oldIndex);
      _photos.insert(newIndex, photo);
      _savedPath = null;
    });
    _saveDraft();
  }

  Future<void> _export({required bool share}) async {
    if (_photos.isEmpty) {
      _message('ابتدا حداقل یک عکس از ملک انتخاب کنید.');
      return;
    }
    setState(() => _busy = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _captureKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('پیش‌نمایش آماده نیست.');
      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) throw StateError('ساخت تصویر انجام نشد.');
      final Uint8List bytes = byteData.buffer.asUint8List();
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/taj_mahal_poster_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      setState(() => _savedPath = file.path);
      if (share) {
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'image/png')],
          text: 'فایل ویژه املاک تاج محل | اسماعیلی',
        );
      } else {
        _message('پوستر با کیفیت بالا در حافظه برنامه ذخیره شد.');
      }
    } catch (error) {
      _message('ساخت پوستر ناموفق بود: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _field(String label, TextEditingController controller,
          {TextInputType keyboard = TextInputType.text}) =>
      TextField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
        onChanged: (_) => setState(() => _savedPath = null),
      );

  Widget _photoGrid() {
    final photoWidgets = _photos.map((file) => Image.file(
      file,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
    )).toList();
    return PropertyPhotoCollage(photos: photoWidgets, layout: _collage);
  }

  Widget _details({bool compact = false}) {
    final text = _current.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${_area.text.trim().isEmpty ? 'متراژ' : _area.text.trim()} متر  |  ${_rooms.text.trim().isEmpty ? 'خواب' : _rooms.text.trim()} خواب  |  طبقه ${_floor.text.trim().isEmpty ? '-' : _floor.text.trim()}',
          textAlign: TextAlign.center,
          style: TextStyle(color: text, fontWeight: FontWeight.w900, fontSize: compact ? 12 : 15),
        ),
        const SizedBox(height: 4),
        Text(_location.text.trim().isEmpty ? 'محدوده ملک' : _location.text.trim(),
            textAlign: TextAlign.center,
            style: TextStyle(color: text, fontSize: compact ? 15 : 19, fontWeight: FontWeight.bold)),
        if (_features.text.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(_features.text.trim(), textAlign: TextAlign.center,
              style: TextStyle(color: text.withOpacity(.9), fontSize: compact ? 9 : 12)),
        ],
        const SizedBox(height: 6),
        Text(_price.text.trim().isEmpty ? 'جهت اطلاع از قیمت تماس بگیرید' : _price.text.trim(),
            textAlign: TextAlign.center,
            style: TextStyle(color: text, fontWeight: FontWeight.w900, fontSize: compact ? 10 : 13)),
      ],
    );
  }

  Widget _brandLine({bool compact = false}) => Text(
        'تاج محل پونک',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _current.text,
          fontWeight: FontWeight.w900,
          letterSpacing: .2,
          fontSize: compact ? 12 : 18,
        ),
      );

  // Keep the photo collage inside a predictable area so changing layouts
  // cannot push the poster's text and property details out of the preview.
  Widget _posterPhotoGrid() => SizedBox(
        height: 220,
        width: double.infinity,
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, constraints) => FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.center,
              child: SizedBox(
                width: constraints.maxWidth,
                child: _photoGrid(),
              ),
            ),
          ),
        ),
      );

  Widget _posterBody() {
    final style = _current;
    final borderRadius = _design == 7 ? 3.0 : (_design == 9 ? 0.0 : 18.0);
    final children = <Widget>[];
    switch (_design) {
      case 0: // Tiffany
        children.addAll([_brandLine(), const SizedBox(height: 9), _posterPhotoGrid(), const SizedBox(height: 9), _details()]);
        break;
      case 1: // Charcoal
        children.addAll([Align(alignment: Alignment.centerRight, child: _brandLine()), const SizedBox(height: 8), _posterPhotoGrid(), const Spacer(), _details(compact: true)]);
        break;
      case 2: // Light classic
        children.addAll([Text('فرصت ویژه خرید', textAlign: TextAlign.center, style: TextStyle(color: style.accent, fontWeight: FontWeight.w900, fontSize: 19)), const SizedBox(height: 7), _posterPhotoGrid(), const SizedBox(height: 8), _details(), const Spacer(), _brandLine(compact: true)]);
        break;
      case 3: // Gold VIP
        children.addAll([Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(border: Border.all(color: style.accent, width: 1.5)), child: _brandLine()), const SizedBox(height: 9), _posterPhotoGrid(), const SizedBox(height: 8), _details(), const Spacer(), Text('EXCLUSIVE PROPERTY', style: TextStyle(color: style.accent, letterSpacing: 2, fontSize: 8, fontWeight: FontWeight.bold))]);
        break;
      case 4: // Black and gold
        children.addAll([Row(children: [Icon(Icons.diamond_outlined, color: style.accent), const SizedBox(width: 6), Expanded(child: _brandLine())]), const SizedBox(height: 8), _posterPhotoGrid(), const SizedBox(height: 8), Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(border: Border.all(color: style.accent)), child: _details(compact: true))]);
        break;
      case 5: // White and gold
        children.addAll([Text('THE PROPERTY COLLECTION', textAlign: TextAlign.center, style: TextStyle(color: style.accent, letterSpacing: 1.8, fontSize: 8)), const SizedBox(height: 5), _posterPhotoGrid(), const SizedBox(height: 9), _details(), const Spacer(), Divider(color: style.accent), _brandLine(compact: true)]);
        break;
      case 6: // Navy silver
        children.addAll([Row(children: [Expanded(child: _brandLine()), Icon(Icons.apartment, color: style.accent, size: 25)]), const SizedBox(height: 8), _posterPhotoGrid(), const Spacer(), _details(), const SizedBox(height: 8), Divider(color: style.accent)]);
        break;
      case 7: // Emerald
        children.addAll([Container(padding: const EdgeInsets.symmetric(vertical: 7), decoration: BoxDecoration(color: style.accent.withOpacity(.16), borderRadius: BorderRadius.circular(8)), child: _brandLine()), const SizedBox(height: 8), _posterPhotoGrid(), const SizedBox(height: 8), _details(), const Spacer(), Icon(Icons.auto_awesome, color: style.accent)]);
        break;
      case 8: // Minimal
        children.addAll([Align(alignment: Alignment.centerRight, child: Text('تاج محل پونک', style: TextStyle(color: style.accent, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold))), const SizedBox(height: 8), _posterPhotoGrid(), const SizedBox(height: 10), _details(), const Spacer(), Divider(color: style.accent), _brandLine(compact: true)]);
        break;
      default: // Editorial magazine
        children.addAll([Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: Text('PROPERTY\nJOURNAL', style: TextStyle(color: style.accent, fontSize: 16, height: .95, fontWeight: FontWeight.w900, letterSpacing: 1.1))), Expanded(child: Align(alignment: Alignment.centerLeft, child: _brandLine(compact: true)))]), const SizedBox(height: 8), _posterPhotoGrid(), const SizedBox(height: 8), Text(_location.text.trim().isEmpty ? 'پیشنهاد ویژه تاج محل' : _location.text.trim(), style: TextStyle(color: style.text, fontSize: 20, fontWeight: FontWeight.w900)), const SizedBox(height: 4), _details(compact: true), const Spacer(), Divider(color: style.accent), const SizedBox.shrink()]);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: style.colors),
        borderRadius: BorderRadius.circular(borderRadius),
        border: _design == 3 || _design == 4 || _design == 5 || _design == 6
            ? Border.all(color: style.accent, width: 1.3)
            : null,
      ),
      padding: EdgeInsets.all(_design == 9 ? 7 : 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('ساخت پوستر فایل ملک',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('چند عکس انتخاب کنید و از بین ۱۰ سبک با چیدمان متفاوت انتخاب کنید.',
            style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        TextField(
          controller: _adText,
          minLines: 4,
          maxLines: 7,
          decoration: const InputDecoration(
            labelText: 'متن کامل آگهی ملک',
            hintText: 'متن آگهی را وارد کنید تا مشخصات قابل تشخیص استخراج شود...',
            alignLabelWithHint: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 6),
        FilledButton.tonalIcon(
          onPressed: _busy ? null : _extractAdDetails,
          icon: const Icon(Icons.auto_fix_high),
          label: const Text('استخراج مشخصات از متن آگهی'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pickPhotos,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(_photos.isEmpty ? 'انتخاب چند عکس از گالری' : 'افزودن عکس از گالری (${_photos.length}/10)'),
        ),
        if (_photos.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('برای انتخاب عکس اصلی، عکس را به ابتدای فهرست بکشید.',
              style: TextStyle(fontSize: 11, color: Colors.black54)),
          SizedBox(
            height: 92,
            child: ReorderableListView(
              scrollDirection: Axis.horizontal,
              onReorder: _reorderPhotos,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  Padding(
                    key: ValueKey(_photos[i].path),
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: SizedBox(
                      width: 78,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(_photos[i], fit: BoxFit.cover)),
                          if (i == 0)
                            const Positioned(left: 3, bottom: 3, child: Icon(Icons.star, color: Colors.amber, size: 17)),
                          Positioned(
                            top: 1, right: 1,
                            child: GestureDetector(
                              onTap: () => _removePhoto(i),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                                child: const Icon(Icons.close, color: Colors.white, size: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        _field('متراژ (متر)', _area, keyboard: TextInputType.number),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _field('تعداد خواب', _rooms, keyboard: TextInputType.number)),
          const SizedBox(width: 8),
          Expanded(child: _field('طبقه', _floor, keyboard: TextInputType.number)),
        ]),
        const SizedBox(height: 8),
        _field('قیمت کل', _price),
        const SizedBox(height: 8),
        _field('محدوده', _location),
        const SizedBox(height: 8),
        _field('امکانات / ویژگی شاخص', _features),
        const SizedBox(height: 12),
        const Text('انتخاب رنگ و هویت بصری', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('انتخاب پالت رنگ', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (var i = 0; i < _styles.length; i++)
              ChoiceChip(
                avatar: CircleAvatar(backgroundColor: _styles[i].accent, radius: 7),
                label: Text(_styles[i].name),
                selected: _style == i,
                onSelected: _busy ? null : (_) { setState(() { _style = i; _savedPath = null; }); _saveDraft(); },
              ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('انتخاب ساختار گرافیکی پوستر', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 7),
        Wrap(spacing: 7, runSpacing: 7, children: [
          for (var i=0;i<_designs.length;i++)
            ChoiceChip(label: Text(_designs[i]), selected: _design==i,
              onSelected: _busy ? null : (_) { setState(() { _design=i; _savedPath=null; }); _saveDraft(); },
              ),
        ]),
        const SizedBox(height: 12),
        const Text('انتخاب کلاژ عکس‌ها', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 7),
        Wrap(spacing: 7, runSpacing: 7, children: [
          for (var i=0;i<_collages.length;i++)
            ChoiceChip(label: Text(_collages[i]), selected: _collage==i,
              onSelected: _busy ? null : (_) { setState(() { _collage=i; _savedPath=null; }); _saveDraft(); },
              ),
        ]),
        const SizedBox(height: 14),
        RepaintBoundary(
          key: _captureKey,
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: _posterBody(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : () => _export(share: true),
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.share_outlined),
          label: Text(_busy ? 'در حال ساخت پوستر...' : 'ساخت و اشتراک‌گذاری پوستر'),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _export(share: false),
          icon: const Icon(Icons.save_alt),
          label: const Text('ذخیره پوستر'),
        ),
        if (_savedPath != null)
          const Text('آخرین پوستر در حافظه داخلی برنامه ذخیره شده است.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 12)),
      ],
    );
  }
}
