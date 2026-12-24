import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class CropStudioPage extends StatefulWidget {
  const CropStudioPage({super.key});

  @override
  State<CropStudioPage> createState() => _CropStudioPageState();
}

class _CropStudioPageState extends State<CropStudioPage> {
  static const _presets = <_CropPreset>[
    _CropPreset('اصل عکس', null, 'بدون برش'),
    _CropPreset('مربع', 1, '۱:۱'),
    _CropPreset('پوستر', 4 / 5, '۴:۵'),
    _CropPreset('استوری', 9 / 16, '۹:۱۶'),
    _CropPreset('عریض', 16 / 9, '۱۶:۹'),
    _CropPreset('افقی', 3 / 2, '۳:۲'),
    _CropPreset('عمودی', 3 / 4, '۳:۴'),
    _CropPreset('آگهی', 5 / 4, '۵:۴'),
  ];
  static const _frameNames = ['بدون قاب', 'سفید', 'مشکی', 'تیفانی', 'طلایی'];
  static const _frameColors = [
    0x00000000,
    0xFFFFFFFF,
    0xFF171717,
    0xFF167C68,
    0xFFD4AF62,
  ];

  int _preset = 0;
  int _frame = 0;
  int _thickness = 2;
  bool _busy = false;
  int _done = 0;
  int _total = 0;
  final List<_CropOutput> _outputs = [];

  Future<Uint8List> _render(XFile source, _CropPreset preset) async {
    final bytes = await File(source.path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw StateError('فرمت عکس خوانده نشد');
    final original = img.bakeOrientation(decoded);
    var result = original;
    final ratio = preset.ratio;
    if (ratio != null) {
      final sourceRatio = original.width / original.height;
      final width = sourceRatio > ratio
          ? (original.height * ratio).round()
          : original.width;
      final height = sourceRatio > ratio
          ? original.height
          : (original.width / ratio).round();
      result = img.copyCrop(
        original,
        x: (original.width - width) ~/ 2,
        y: (original.height - height) ~/ 2,
        width: width,
        height: height,
      );
    }

    final padding = _frame == 0 ? 0 : _thickness * 8;
    if (padding > 0) {
      final color = _frameColors[_frame];
      final canvas = img.Image(
        width: result.width + padding * 2,
        height: result.height + padding * 2,
        numChannels: 4,
      );
      img.fill(
        canvas,
        color: img.ColorRgba8(
          (color >> 16) & 255,
          (color >> 8) & 255,
          color & 255,
          255,
        ),
      );
      img.compositeImage(canvas, result, dstX: padding, dstY: padding);
      // A subtle inner keyline makes the selected frame look intentional.
      if (_frame == 4 && padding >= 16) {
        img.drawRect(
          canvas,
          x1: 3,
          y1: 3,
          x2: canvas.width - 4,
          y2: canvas.height - 4,
          color: img.ColorRgba8(255, 244, 211, 255),
          thickness: 1,
        );
      }
      result = canvas;
    }
    return Uint8List.fromList(img.encodePng(result));
  }

  String _safeName(String value) {
    final dot = value.lastIndexOf('.');
    final base = dot > 0 ? value.substring(0, dot) : value;
    return base.replaceAll(RegExp(r'[^\w\u0600-\u06FF-]+'), '_');
  }

  Future<void> _choose({required bool allSizes}) async {
    try {
      final selected = await ImagePicker().pickMultiImage();
      if (selected.isEmpty || !mounted) return;
      final chosenPresets = allSizes ? _presets : [_presets[_preset]];
      setState(() {
        _busy = true;
        _done = 0;
        _total = selected.length * chosenPresets.length;
        _outputs.clear();
      });

      for (final source in selected) {
        for (final preset in chosenPresets) {
          try {
            final bytes = await _render(source, preset);
            final decoded = img.decodePng(bytes);
            if (!mounted) return;
            setState(() {
              _outputs.add(_CropOutput(
                name: '${_safeName(source.name)}_${preset.fileTag}.png',
                bytes: bytes,
                width: decoded?.width ?? 0,
                height: decoded?.height ?? 0,
                preset: preset.label,
                framed: _frame != 0,
              ));
              _done++;
            });
          } catch (error) {
            if (!mounted) return;
            setState(() => _done++);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('خطا در ${source.name}: $error')),
            );
          }
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('انتخاب عکس ناموفق بود: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<List<XFile>> _writeFiles() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/TajMahalCrops');
    await folder.create(recursive: true);
    final files = <XFile>[];
    for (var i = 0; i < _outputs.length; i++) {
      final item = _outputs[i];
      final path = '${folder.path}/${DateTime.now().microsecondsSinceEpoch}_${i}_${item.name}';
      final file = File(path);
      await file.writeAsBytes(item.bytes, flush: true);
      files.add(XFile(file.path, mimeType: 'image/png'));
    }
    return files;
  }

  Future<void> _saveAll() async {
    try {
      final files = await _writeFiles();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${files.length} تصویر در پوشه داخلی برنامه ذخیره شد؛ برای انتقال به گالری از اشتراک‌گذاری استفاده کن.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره ناموفق: $error')),
        );
      }
    }
  }

  Future<void> _shareAll() async {
    try {
      final files = await _writeFiles();
      await Share.shareXFiles(files, text: 'خروجی کراپ عکس‌ها | تاج محل پونک');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('اشتراک‌گذاری ناموفق: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('کراپ حرفه‌ای عکس‌ها')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: const [
                  Icon(Icons.auto_awesome_mosaic, size: 32, color: Color(0xFF167C68)),
                  SizedBox(height: 8),
                  Text(
                    'یک عکس یا چند عکس را انتخاب کن و در اندازه‌های آماده خروجی بگیر.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'برش فعلی از مرکز تصویر انجام می‌شود؛ تشخیص سوژه با هوش مصنوعی در این نسخه فعال نیست. خروجی PNG است.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('اندازه خروجی', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: List.generate(_presets.length, (index) {
              final item = _presets[index];
              return ChoiceChip(
                label: Text('${item.label}  ${item.ratioLabel}'),
                selected: _preset == index,
                onSelected: _busy ? null : (_) => setState(() => _preset = index),
              );
            }),
          ),
          const SizedBox(height: 14),
          const Text('قاب دور عکس', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: List.generate(_frameNames.length, (index) {
              return ChoiceChip(
                label: Text(_frameNames[index]),
                avatar: index == 0
                    ? const Icon(Icons.crop_free, size: 16)
                    : CircleAvatar(
                        radius: 8,
                        backgroundColor: Color(_frameColors[index]),
                      ),
                selected: _frame == index,
                onSelected: _busy ? null : (_) => setState(() => _frame = index),
              );
            }),
          ),
          if (_frame > 0) ...[
            const SizedBox(height: 8),
            Text('ضخامت قاب: $_thickness'),
            Slider(
              value: _thickness.toDouble(),
              min: 1,
              max: 6,
              divisions: 5,
              onChanged: _busy ? null : (value) => setState(() => _thickness = value.round()),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : () => _choose(allSizes: false),
            icon: const Icon(Icons.crop),
            label: Text('انتخاب عکس و ساخت: ${_presets[_preset].label}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _choose(allSizes: true),
            icon: const Icon(Icons.collections),
            label: const Text('ساخت همه اندازه‌ها برای هر عکس'),
          ),
          if (_busy) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: _total == 0 ? null : _done / _total),
            const SizedBox(height: 5),
            Text('پردازش $_done از $_total خروجی', textAlign: TextAlign.center),
          ],
          if (_outputs.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'خروجی‌های آماده: ${_outputs.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: _busy ? null : () => setState(_outputs.clear),
                  child: const Text('پاک‌کردن'),
                ),
              ],
            ),
            for (final item in _outputs)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(item.bytes, width: 64, height: 64, fit: BoxFit.cover),
                  ),
                  title: Text(item.preset, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${item.width} × ${item.height} پیکسل • ${item.name}'),
                  isThreeLine: true,
                ),
              ),
            FilledButton.icon(
              onPressed: _busy ? null : _saveAll,
              icon: const Icon(Icons.save_alt),
              label: const Text('ذخیره همه در حافظه برنامه'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _shareAll,
              icon: const Icon(Icons.share),
              label: const Text('اشتراک‌گذاری همه خروجی‌ها'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CropPreset {
  const _CropPreset(this.label, this.ratio, this.ratioLabel);
  final String label;
  final double? ratio;
  final String ratioLabel;
  String get fileTag => ratio == null
      ? 'original'
      : ratioLabel.replaceAll(':', 'x');
}

class _CropOutput {
  const _CropOutput({
    required this.name,
    required this.bytes,
    required this.width,
    required this.height,
    required this.preset,
    required this.framed,
  });

  final String name;
  final Uint8List bytes;
  final int width;
  final int height;
  final String preset;
  final bool framed;
}
