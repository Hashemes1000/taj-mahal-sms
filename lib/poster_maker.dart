import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class _PosterStyle {
  const _PosterStyle(this.name, this.colors, this.accent, this.text, this.layout);
  final String name;
  final List<Color> colors;
  final Color accent;
  final Color text;
  final int layout;
}

class PosterMakerPage extends StatefulWidget {
  const PosterMakerPage({super.key});

  @override
  State<PosterMakerPage> createState() => _PosterMakerPageState();
}

class _PosterMakerPageState extends State<PosterMakerPage> {
  final _captureKey = GlobalKey();
  final _picker = ImagePicker();
  final _area = TextEditingController();
  final _rooms = TextEditingController(text: '2');
  final _floor = TextEditingController();
  final _price = TextEditingController();
  final _location = TextEditingController(text: 'پونک');
  final _features = TextEditingController(text: 'فول امکانات');
  final List<File> _photos = [];
  int _style = 0;
  int _collage = 0;
  bool _busy = false;
  String? _savedPath;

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
    _PosterStyle('فانتزی یاسی', [Color(0xFF302044), Color(0xFF9B78C8)], Color(0xFFF0D7FF), Colors.white, 7),
    _PosterStyle('صورتی رزگلد', [Color(0xFF542D3B), Color(0xFFD99A9C)], Color(0xFFFFD8D0), Colors.white, 3),
    _PosterStyle('آبی آسمانی', [Color(0xFF123B61), Color(0xFF63B8D9)], Color(0xFFD8F5FF), Colors.white, 6),
    _PosterStyle('مرجانی شاد', [Color(0xFF8C3D3B), Color(0xFFFF9278)], Color(0xFFFFE0C9), Colors.white, 0),
    _PosterStyle('بنفش نئونی', [Color(0xFF1E123C), Color(0xFF6236A5)], Color(0xFFE6C8FF), Colors.white, 4),
    _PosterStyle('پاستلی لطیف', [Color(0xFFF6E8E8), Color(0xFFDCEBE8)], Color(0xFFB77D91), Color(0xFF453A48), 2),
    _PosterStyle('شکلاتی و کاراملی', [Color(0xFF38251F), Color(0xFF9B6745)], Color(0xFFE7BD8D), Colors.white, 3),
    _PosterStyle('آبی نفتی و مسی', [Color(0xFF102E39), Color(0xFF23606A)], Color(0xFFD99A70), Colors.white, 6),
    _PosterStyle('سبز نعنایی', [Color(0xFF174E4A), Color(0xFF8CCFC0)], Color(0xFFD9FFF2), Colors.white, 0),
    _PosterStyle('یاقوتی', [Color(0xFF3B1428), Color(0xFF8C294B)], Color(0xFFFFC5D5), Colors.white, 4),
    _PosterStyle('سفید یخی', [Color(0xFFF8FCFF), Color(0xFFDDEAF2)], Color(0xFF6698B5), Color(0xFF243746), 8),
    _PosterStyle('زیتونی و شامپاینی', [Color(0xFF343D2B), Color(0xFF78815A)], Color(0xFFE8D6A8), Colors.white, 5),
    _PosterStyle('نارنجی انرژی', [Color(0xFF71391F), Color(0xFFE58B43)], Color(0xFFFFD7A3), Colors.white, 0),
    _PosterStyle('آبی سلطنتی', [Color(0xFF101D55), Color(0xFF405DB0)], Color(0xFFD8DFFF), Colors.white, 6),
    _PosterStyle('مشکی یخی', [Color(0xFF101418), Color(0xFF3B4852)], Color(0xFF9FE6E8), Colors.white, 4),
    _PosterStyle('کرم و رز', [Color(0xFFF4E7DF), Color(0xFFE5C8C0)], Color(0xFF9D5E63), Color(0xFF392B2B), 9),
    _PosterStyle('سبز جنگلی', [Color(0xFF102F25), Color(0xFF426B4D)], Color(0xFFC9D8A5), Colors.white, 7),
    _PosterStyle('طلوع طلایی', [Color(0xFF6C4525), Color(0xFFD9A64E)], Color(0xFFFFE5A8), Colors.white, 3),
    _PosterStyle('یاسی و نقره‌ای', [Color(0xFF39334F), Color(0xFF8C86A8)], Color(0xFFE7E2F3), Colors.white, 6),
  ];

  _PosterStyle get _current => _styles[_style];

  @override
  void dispose() {
    _area.dispose();
    _rooms.dispose();
    _floor.dispose();
    _price.dispose();
    _location.dispose();
    _features.dispose();
    super.dispose();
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
  }

  void _reorderPhotos(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex--;
      final photo = _photos.removeAt(oldIndex);
      _photos.insert(newIndex, photo);
      _savedPath = null;
    });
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

  static const _collageNames = [
    'شبکه‌ای',
    'عکس شاخص چپ',
    'عکس شاخص بالا',
    'نامتقارن',
    'ردیفی',
    'مجله‌ای',
  ];

  List<Rect> _collageRects(int count) {
    // All layouts must return exactly one rectangle per selected photo.
    if (count <= 0) return const [];
    if (count == 1) return const [Rect.fromLTWH(0, 0, 1, 1)];

    List<Rect> grid() {
      final columns = count == 2 ? 2 : (count <= 4 ? 2 : 3);
      final rows = (count / columns).ceil();
      return List.generate(count, (i) {
        final col = i % columns;
        final row = i ~/ columns;
        return Rect.fromLTWH(col / columns, row / rows, 1 / columns, 1 / rows);
      });
    }

    List<Rect> result;
    switch (_collage) {
      case 1:
        if (count == 2) {
          result = const [Rect.fromLTWH(0,0,.66,1), Rect.fromLTWH(.67,0,.33,1)];
        } else if (count == 3) {
          result = const [Rect.fromLTWH(0,0,.64,1), Rect.fromLTWH(.65,0,.35,.495), Rect.fromLTWH(.65,.505,.35,.495)];
        } else if (count == 4) {
          result = const [Rect.fromLTWH(0,0,.62,1), Rect.fromLTWH(.63,0,.37,.33), Rect.fromLTWH(.63,.34,.37,.32), Rect.fromLTWH(.63,.67,.37,.33)];
        } else {
          result = grid();
        }
        break;
      case 2:
        if (count == 2) {
          result = const [Rect.fromLTWH(0,0,1,.65), Rect.fromLTWH(0,.66,1,.34)];
        } else if (count == 3) {
          result = const [Rect.fromLTWH(0,0,1,.62), Rect.fromLTWH(0,.63,.495,.37), Rect.fromLTWH(.505,.63,.495,.37)];
        } else if (count == 4) {
          result = const [Rect.fromLTWH(0,0,1,.58), Rect.fromLTWH(0,.59,.495,.41), Rect.fromLTWH(.505,.59,.245,.41), Rect.fromLTWH(.76,.59,.24,.41)];
        } else {
          result = grid();
        }
        break;
      case 3:
        if (count == 2) {
          result = const [Rect.fromLTWH(0,0,.55,1), Rect.fromLTWH(.56,0,.44,1)];
        } else if (count == 3) {
          result = const [Rect.fromLTWH(0,0,.55,.58), Rect.fromLTWH(.56,0,.44,1), Rect.fromLTWH(0,.59,.55,.41)];
        } else if (count == 4) {
          result = const [Rect.fromLTWH(0,0,.55,.58), Rect.fromLTWH(.56,0,.44,.49), Rect.fromLTWH(0,.59,.27,.41), Rect.fromLTWH(.28,.59,.27,.41)];
        } else {
          result = grid();
        }
        break;
      case 4:
        result = List.generate(count, (i) =>
            Rect.fromLTWH(0, i / count, 1, 1 / count));
        break;
      case 5:
        if (count == 2) {
          result = const [Rect.fromLTWH(0,0,.7,1), Rect.fromLTWH(.71,0,.29,1)];
        } else if (count == 3) {
          result = const [Rect.fromLTWH(0,0,.7,1), Rect.fromLTWH(.71,0,.29,.495), Rect.fromLTWH(.71,.505,.29,.495)];
        } else if (count == 4) {
          result = const [Rect.fromLTWH(0,0,.7,.66), Rect.fromLTWH(.71,0,.29,.66), Rect.fromLTWH(0,.67,.33,.33), Rect.fromLTWH(.34,.67,.66,.33)];
        } else if (count == 5) {
          result = const [Rect.fromLTWH(0,0,.7,.66), Rect.fromLTWH(.71,0,.29,.66), Rect.fromLTWH(0,.67,.33,.33), Rect.fromLTWH(.34,.67,.33,.33), Rect.fromLTWH(.68,.67,.32,.33)];
        } else {
          result = grid();
        }
        break;
      default:
        result = grid();
    }
    return result.length == count ? result : grid();
  }

  Widget _photoGrid() {
    if (_photos.isEmpty) {
      return Container(
        color: Colors.black12,
        width: double.infinity,
        child: Icon(Icons.home_work_outlined,
            size: 62, color: _current.text.withOpacity(.65)),
      );
    }
    final rects = _collageRects(_photos.length);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxWidth * .72,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (var index = 0; index < _photos.length; index++)
                Positioned(
                  left: rects[index].left * constraints.maxWidth,
                  top: rects[index].top * constraints.maxWidth * .72,
                  width: rects[index].width * constraints.maxWidth,
                  height: rects[index].height * constraints.maxWidth * .72,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(_current.layout == 8 ? 2 : 8),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_photos[index], fit: BoxFit.cover),
                          if (index == 0)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _current.accent,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text('عکس اصلی',
                                  style: TextStyle(color: _current.colors.first, fontSize: 8, fontWeight: FontWeight.bold)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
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

  Widget _brandLine({bool compact = false}) => Column(
        children: [
          Text('TAJ MAHAL  |  V.I.P',
              style: TextStyle(color: _current.text, fontWeight: FontWeight.w900,
                  letterSpacing: _current.layout == 9 ? 2.4 : 1.1,
                  fontSize: compact ? 10 : 13)),
          const SizedBox(height: 3),
          Text('اسماعیلی | مشاور تخصصی خرید و فروش منطقه ۲ و ۵',
              textAlign: TextAlign.center,
              style: TextStyle(color: _current.text, fontSize: compact ? 8 : 10, fontWeight: FontWeight.w700)),
          Text('املاک تاج محل | شعبه پونک، میرزابابایی',
              textAlign: TextAlign.center,
              style: TextStyle(color: _current.text.withOpacity(.8), fontSize: compact ? 7 : 9)),
        ],
      );

  Widget _posterBody() {
    final style = _current;
    final borderRadius = style.layout == 8 ? 3.0 : (style.layout == 9 ? 0.0 : 18.0);
    final children = <Widget>[];
    switch (style.layout) {
      case 0: // Tiffany
        children.addAll([_brandLine(), const SizedBox(height: 9), _photoGrid(), const SizedBox(height: 9), _details()]);
        break;
      case 1: // Charcoal
        children.addAll([Align(alignment: Alignment.centerRight, child: _brandLine()), const SizedBox(height: 8), _photoGrid(), const Spacer(), _details(compact: true)]);
        break;
      case 2: // Light classic
        children.addAll([Text('فرصت ویژه خرید', textAlign: TextAlign.center, style: TextStyle(color: style.accent, fontWeight: FontWeight.w900, fontSize: 19)), const SizedBox(height: 7), _photoGrid(), const SizedBox(height: 8), _details(), const Spacer(), _brandLine(compact: true)]);
        break;
      case 3: // Gold VIP
        children.addAll([Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(border: Border.all(color: style.accent, width: 1.5)), child: _brandLine()), const SizedBox(height: 9), _photoGrid(), const SizedBox(height: 8), _details(), const Spacer(), Text('EXCLUSIVE PROPERTY', style: TextStyle(color: style.accent, letterSpacing: 2, fontSize: 8, fontWeight: FontWeight.bold))]);
        break;
      case 4: // Black and gold
        children.addAll([Row(children: [Icon(Icons.diamond_outlined, color: style.accent), const SizedBox(width: 6), Expanded(child: _brandLine())]), const SizedBox(height: 8), _photoGrid(), const SizedBox(height: 8), Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(border: Border.all(color: style.accent)), child: _details(compact: true))]);
        break;
      case 5: // White and gold
        children.addAll([Text('THE PROPERTY COLLECTION', textAlign: TextAlign.center, style: TextStyle(color: style.accent, letterSpacing: 1.8, fontSize: 8)), const SizedBox(height: 5), _photoGrid(), const SizedBox(height: 9), _details(), const Spacer(), Divider(color: style.accent), _brandLine(compact: true)]);
        break;
      case 6: // Navy silver
        children.addAll([Row(children: [Expanded(child: _brandLine()), Icon(Icons.apartment, color: style.accent, size: 25)]), const SizedBox(height: 8), _photoGrid(), const Spacer(), _details(), const SizedBox(height: 8), Divider(color: style.accent)]);
        break;
      case 7: // Emerald
        children.addAll([Container(padding: const EdgeInsets.symmetric(vertical: 7), decoration: BoxDecoration(color: style.accent.withOpacity(.16), borderRadius: BorderRadius.circular(8)), child: _brandLine()), const SizedBox(height: 8), _photoGrid(), const SizedBox(height: 8), _details(), const Spacer(), Icon(Icons.auto_awesome, color: style.accent)]);
        break;
      case 8: // Minimal
        children.addAll([Align(alignment: Alignment.centerRight, child: Text('TAJ MAHAL / PROPERTY', style: TextStyle(color: style.accent, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold))), const SizedBox(height: 8), _photoGrid(), const SizedBox(height: 10), _details(), const Spacer(), Divider(color: style.accent), _brandLine(compact: true)]);
        break;
      default: // Editorial magazine
        children.addAll([Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: Text('PROPERTY\nJOURNAL', style: TextStyle(color: style.accent, fontSize: 16, height: .95, fontWeight: FontWeight.w900, letterSpacing: 1.1))), Expanded(child: Align(alignment: Alignment.centerLeft, child: _brandLine(compact: true)))]), const SizedBox(height: 8), _photoGrid(), const SizedBox(height: 8), Text(_location.text.trim().isEmpty ? 'پیشنهاد ویژه تاج محل' : _location.text.trim(), style: TextStyle(color: style.text, fontSize: 20, fontWeight: FontWeight.w900)), const SizedBox(height: 4), _details(compact: true), const Spacer(), Divider(color: style.accent), Text('CURATED BY TAJ MAHAL V.I.P', textAlign: TextAlign.center, style: TextStyle(color: style.accent, fontSize: 7, letterSpacing: 1.4))]);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: style.colors),
        borderRadius: BorderRadius.circular(borderRadius),
        border: style.layout == 3 || style.layout == 4 || style.layout == 5 || style.layout == 6
            ? Border.all(color: style.accent, width: 1.3)
            : null,
      ),
      padding: EdgeInsets.all(style.layout == 9 ? 10 : 13),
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
        const Text('انتخاب سبک طراحی', style: TextStyle(fontWeight: FontWeight.bold)),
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
                onSelected: _busy ? null : (_) => setState(() { _style = i; _savedPath = null; }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text('انتخاب مدل کلاژ عکس‌ها', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (var i = 0; i < _collageNames.length; i++)
              ChoiceChip(
                avatar: Icon(
                  [Icons.grid_view, Icons.view_sidebar, Icons.view_agenda, Icons.dashboard_customize, Icons.view_stream, Icons.auto_awesome_mosaic][i],
                  size: 16,
                ),
                label: Text(_collageNames[i]),
                selected: _collage == i,
                onSelected: _busy ? null : (_) => setState(() { _collage = i; _savedPath = null; }),
              ),
          ],
        ),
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
