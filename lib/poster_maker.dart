import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
  File? _photo;
  int _theme = 0;
  bool _busy = false;
  String? _savedPath;

  static const _themes = [
    [Color(0xFF0F6658), Color(0xFF42B7A0)],
    [Color(0xFF20252B), Color(0xFF59636E)],
    [Color(0xFFEEECE5), Color(0xFFD8D2C4)],
  ];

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

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 94,
      maxWidth: 2400,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _photo = File(picked.path);
      _savedPath = null;
    });
  }

  Future<void> _export({required bool share}) async {
    if (_photo == null) {
      _message('ابتدا عکس اصلی ملک را انتخاب کنید.');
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

  @override
  Widget build(BuildContext context) {
    final darkText = _theme == 2 ? const Color(0xFF24332F) : Colors.white;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('ساخت پوستر فایل ملک',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('عکس و مشخصات را وارد کنید؛ خروجی آماده اشتراک‌گذاری است.',
            style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pickPhoto,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(_photo == null ? 'انتخاب عکس اصلی ملک' : 'تغییر عکس ملک'),
        ),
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
        const Text('قالب پوستر', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (var i = 0; i < _themes.length; i++)
            ChoiceChip(
              label: Text(['تیفانی', 'ذغالی', 'روشن'][i]),
              selected: _theme == i,
              onSelected: (_) => setState(() {
                _theme = i;
                _savedPath = null;
              }),
            ),
        ]),
        const SizedBox(height: 14),
        RepaintBoundary(
          key: _captureKey,
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _themes[_theme],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.all(13),
              child: Column(
                children: [
                  Text('TAJ MAHAL  |  V.I.P',
                      style: TextStyle(
                        color: darkText,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      )),
                  const SizedBox(height: 10),
                  Expanded(
                    flex: 7,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _photo == null
                          ? Container(
                              color: Colors.black12,
                              width: double.infinity,
                              child: Icon(Icons.home_work_outlined,
                                  size: 70, color: darkText.withOpacity(.8)),
                            )
                          : Image.file(_photo!, fit: BoxFit.cover,
                              width: double.infinity),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${_area.text.trim().isEmpty ? 'متراژ' : _area.text.trim()} متر  |  ${_rooms.text.trim().isEmpty ? 'خواب' : _rooms.text.trim()} خواب  |  طبقه ${_floor.text.trim().isEmpty ? '-' : _floor.text.trim()}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: darkText,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(_location.text.trim().isEmpty ? 'محدوده ملک' : _location.text.trim(),
                      style: TextStyle(color: darkText, fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(_features.text.trim(),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: darkText, fontSize: 12)),
                  const SizedBox(height: 7),
                  Text(_price.text.trim().isEmpty ? 'جهت اطلاع از قیمت تماس بگیرید' : _price.text.trim(),
                      style: TextStyle(color: darkText,
                          fontWeight: FontWeight.w800, fontSize: 13)),
                  const Spacer(),
                  Text('اسماعیلی | مشاور تخصصی خرید و فروش منطقه ۲ و ۵',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: darkText, fontSize: 10,
                          fontWeight: FontWeight.w700)),
                  Text('املاک تاج محل | شعبه پونک، میرزابابایی',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: darkText.withOpacity(.85), fontSize: 9)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : () => _export(share: true),
          icon: _busy
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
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
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 12)),
      ],
    );
  }
}
