import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image/image.dart' as img;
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

  Widget _posterPhotoGrid() => ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: FittedBox(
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
    final compact = _design == 1 || _design == 4 || _design == 8 || _design == 9;
    final radius = _design == 7 ? 3.0 : (_design == 9 ? 0.0 : 16.0);
    final heading = _design == 2
        ? 'فرصت ویژه خرید'
        : _design == 5
            ? 'THE PROPERTY COLLECTION'
            : _design == 9
                ? 'PROPERTY JOURNAL'
                : 'تاج محل پونک';

    return LayoutBuilder(
      builder: (context, constraints) {
        final short = constraints.maxHeight < 470;
        final horizontal = short ? 7.0 : 10.0;
        return Container(
          width: double.infinity,
          height: constraints.maxHeight,
          padding: EdgeInsets.all(horizontal),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: style.colors,
            ),
            borderRadius: BorderRadius.circular(radius),
            border: _design == 3 || _design == 4 || _design == 5 || _design == 6
                ? Border.all(color: style.accent, width: 1.2)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_design == 9)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        heading,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: style.accent,
                          fontSize: short ? 9 : 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    _brandLine(compact: true),
                  ],
                )
              else
                Container(
                  padding: EdgeInsets.symmetric(vertical: short ? 3 : 6, horizontal: 5),
                  decoration: _design == 3 || _design == 4
                      ? BoxDecoration(border: Border.all(color: style.accent))
                      : _design == 7
                          ? BoxDecoration(
                              color: style.accent.withOpacity(.16),
                              borderRadius: BorderRadius.circular(7),
                            )
                          : null,
                  child: Text(
                    heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: _design == 1 || _design == 8
                        ? TextAlign.right
                        : TextAlign.center,
                    style: TextStyle(
                      color: _design == 2 || _design == 5 ? style.accent : style.text,
                      fontWeight: FontWeight.w900,
                      fontSize: short ? 12 : (compact ? 14 : 17),
                      letterSpacing: _design == 5 ? 1 : .2,
                    ),
                  ),
                ),
              SizedBox(height: short ? 4 : 7),
              Expanded(
                flex: 7,
                child: _photos.isEmpty
                    ? _posterPhotoGrid()
                    : _posterPhotoGrid(),
              ),
              SizedBox(height: short ? 4 : 7),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: short ? 105 : 135),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: constraints.maxWidth - horizontal * 2,
                    child: _details(compact: short || compact),
                  ),
                ),
              ),
              if (_design == 3 || _design == 5 || _design == 6 || _design == 8) ...[
                SizedBox(height: short ? 2 : 5),
                Divider(height: 1, color: style.accent),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFE1F2ED),
              child: Icon(Icons.auto_fix_high, color: Color(0xFF167C68)),
            ),
            title: const Text('کراپ هوشمند حاشیه‌های سیاه عکس',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('فقط حاشیه سیاه را حذف کن؛ بدون کوچک‌کردن یا فشرده‌سازی عکس'),
            trailing: const Icon(Icons.chevron_left),
            onTap: _busy ? null : () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LosslessBlackCropPage()),
            ),
          ),
        ),
        const SizedBox(height: 10),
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


/// Removes only contiguous, almost completely black outer rows and columns.
/// The crop is pixel-based: it never scales the remaining image. PNG output
/// keeps the decoded pixel values losslessly (the original JPEG compression,
/// if any, cannot be reversed).
class LosslessBlackCropPage extends StatefulWidget {
  const LosslessBlackCropPage({super.key});

  @override
  State<LosslessBlackCropPage> createState() => _LosslessBlackCropPageState();
}

class _LosslessBlackCropPageState extends State<LosslessBlackCropPage> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _croppedBytes;
  String? _sourceName;
  String? _savedPath;
  int? _originalWidth;
  int? _originalHeight;
  int? _croppedWidth;
  int? _croppedHeight;
  bool _busy = false;
  bool _didCrop = false;

  bool _isDark(img.Pixel pixel) =>
      pixel.a < 16 ||
      (pixel.r <= 32 && pixel.g <= 32 && pixel.b <= 32);

  bool _mostlyDarkRow(img.Image image, int y) {
    var dark = 0;
    for (var x = 0; x < image.width; x++) {
      if (_isDark(image.getPixel(x, y))) dark++;
    }
    return dark / image.width >= 0.985;
  }

  bool _mostlyDarkColumn(img.Image image, int x) {
    var dark = 0;
    for (var y = 0; y < image.height; y++) {
      if (_isDark(image.getPixel(x, y))) dark++;
    }
    return dark / image.height >= 0.985;
  }

  Future<void> _chooseAndCrop() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      setState(() {
        _busy = true;
        _savedPath = null;
      });
      final bytes = await File(picked.path).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) throw StateError('فرمت عکس قابل خواندن نیست.');
      final oriented = img.bakeOrientation(decoded);
      var left = 0;
      var top = 0;
      var right = oriented.width;
      var bottom = oriented.height;

      while (top < bottom - 1 && _mostlyDarkRow(oriented, top)) top++;
      while (bottom > top + 1 && _mostlyDarkRow(oriented, bottom - 1)) bottom--;
      while (left < right - 1 && _mostlyDarkColumn(oriented, left)) left++;
      while (right > left + 1 && _mostlyDarkColumn(oriented, right - 1)) right--;

      // Reject over-aggressive detection; never remove most of a real photo.
      if ((right - left) < oriented.width * 0.55 ||
          (bottom - top) < oriented.height * 0.55) {
        left = 0;
        top = 0;
        right = oriented.width;
        bottom = oriented.height;
      }

      final cropped = img.copyCrop(
        oriented,
        x: left,
        y: top,
        width: right - left,
        height: bottom - top,
      );
      final png = Uint8List.fromList(img.encodePng(cropped));
      if (!mounted) return;
      setState(() {
        _croppedBytes = png;
        _sourceName = picked.name;
        _originalWidth = oriented.width;
        _originalHeight = oriented.height;
        _croppedWidth = cropped.width;
        _croppedHeight = cropped.height;
        _didCrop = left != 0 || top != 0 ||
            right != oriented.width || bottom != oriented.height;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('پردازش عکس انجام نشد: $error')),
      );
    }
  }

  Future<void> _save() async {
    final bytes = _croppedBytes;
    if (bytes == null) return;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/taj_mahal_crop_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      setState(() => _savedPath = file.path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عکس کراپ‌شده با خروجی PNG بدون افت اضافه ذخیره شد.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ذخیره عکس ناموفق بود: $error')),
      );
    }
  }

  Future<void> _share() async {
    final bytes = _croppedBytes;
    if (bytes == null) return;
    final directory = await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}/taj_mahal_crop_share.png',
    );
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path, mimeType: 'image/png')]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('کراپ هوشمند عکس')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'این ابزار فقط نوارهای سیاهِ چسبیده به لبه‌های عکس را حذف می‌کند. عکس بزرگ‌نمایی یا فشرده نمی‌شود و خروجی PNG با حفظ پیکسل‌های باقی‌مانده ساخته می‌شود.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _chooseAndCrop,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(_busy ? 'در حال بررسی عکس...' : 'انتخاب عکس و حذف حاشیه سیاه'),
        ),
        if (_busy) ...[
          const SizedBox(height: 20),
          const Center(child: CircularProgressIndicator()),
        ],
        if (_croppedBytes != null) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(_croppedBytes!, fit: BoxFit.contain),
          ),
          const SizedBox(height: 10),
          Text('عکس: ${_sourceName ?? ''}', textAlign: TextAlign.center),
          Text(
            'ابعاد اصلی: ${_originalWidth} × ${_originalHeight} پیکسل',
            textAlign: TextAlign.center,
          ),
          Text(
            'ابعاد خروجی: ${_croppedWidth} × ${_croppedHeight} پیکسل',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            _didCrop
                ? 'حاشیه سیاه شناسایی و حذف شد.'
                : 'حاشیه سیاه قابل تشخیص پیدا نشد؛ عکس بدون برش حفظ شد.',
            textAlign: TextAlign.center,
          ),
          if (_savedPath != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              'مسیر ذخیره: $_savedPath',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_alt),
            label: const Text('ذخیره عکس با کیفیت اصلی'),
          ),
          OutlinedButton.icon(
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
            label: const Text('اشتراک‌گذاری عکس کراپ‌شده'),
          ),
        ],
      ],
    ),
  );
}
