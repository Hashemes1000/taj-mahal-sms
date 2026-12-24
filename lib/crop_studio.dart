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
  static const labels = ['حفظ کادر اصلی', 'مربع ۱:۱', 'پوستر ۴:۵', 'عریض ۱۶:۹', '۳:۲', 'عمودی ۳:۴'];
  static const ratios = <double?>[null, 1, 4 / 5, 16 / 9, 3 / 2, 3 / 4];
  static const frameLabels = ['بدون قاب', 'سفید', 'مشکی', 'تیفانی', 'طلایی'];
  static const frameColors = [0x00000000, 0xFFFFFFFF, 0xFF171717, 0xFF167C68, 0xFFD4AF62];
  int preset = 0, frame = 0, thickness = 3, done = 0, total = 0;
  bool busy = false;
  final List<_CropOutput> outputs = [];

  Future<_CropOutput> process(XFile file) async {
    final decoded = img.decodeImage(await File(file.path).readAsBytes());
    if (decoded == null) throw StateError('فرمت عکس خوانده نشد');
    final original = img.bakeOrientation(decoded);
    var result = original;
    final ratio = ratios[preset];
    if (ratio != null) {
      final sourceRatio = original.width / original.height;
      final w = sourceRatio > ratio ? (original.height * ratio).round() : original.width;
      final h = sourceRatio > ratio ? original.height : (original.width / ratio).round();
      result = img.copyCrop(original, x: (original.width-w)~/2, y: (original.height-h)~/2, width: w, height: h);
    }
    final pad = frame == 0 ? 0 : thickness * 12;
    if (pad > 0) {
      final c = frameColors[frame];
      final canvas = img.Image(width: result.width + pad*2, height: result.height + pad*2, numChannels: 4);
      img.fill(canvas, color: img.ColorRgba8((c>>16)&255, (c>>8)&255, c&255, 255));
      img.compositeImage(canvas, result, dstX: pad, dstY: pad);
      result = canvas;
    }
    return _CropOutput(file.name, Uint8List.fromList(img.encodePng(result)), result.width, result.height, pad > 0);
  }

  Future<void> choose() async {
    try {
      final selected = await ImagePicker().pickMultiImage();
      if (selected.isEmpty || !mounted) return;
      setState(() { busy=true; done=0; total=selected.length; outputs.clear(); });
      for (var i=0; i<selected.length; i++) {
        try {
          final item = await process(selected[i]);
          if (!mounted) return;
          setState(() { outputs.add(item); done=i+1; });
        } catch (e) {
          if (!mounted) return;
          setState(() => done=i+1);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطا در ' + selected[i].name + ': ' + e.toString())));
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('انتخاب عکس ناموفق بود: ' + e.toString())));
    } finally { if (mounted) setState(() => busy=false); }
  }

  Future<List<XFile>> writeFiles() async {
    final dir = await getApplicationDocumentsDirectory();
    final list = <XFile>[];
    for (var i=0; i<outputs.length; i++) {
      final f = File(dir.path + '/taj_crop_' + DateTime.now().microsecondsSinceEpoch.toString() + '_' + i.toString() + '.png');
      await f.writeAsBytes(outputs[i].bytes, flush:true);
      list.add(XFile(f.path, mimeType:'image/png'));
    }
    return list;
  }

  Future<void> saveAll() async {
    try {
      final files = await writeFiles();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(files.length.toString() + ' عکس در حافظه برنامه ذخیره شد.')));
    } catch(e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ذخیره ناموفق: ' + e.toString()))); }
  }

  Future<void> shareAll() async {
    try { await Share.shareXFiles(await writeFiles(), text:'عکس‌های کراپ‌شده | تاج محل پونک'); }
    catch(e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('اشتراک‌گذاری ناموفق: ' + e.toString()))); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('کراپ حرفه‌ای عکس‌ها')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('چند عکس را یک‌جا انتخاب کن؛ کراپ‌ها پشت‌سرهم انجام می‌شوند. قاب دور عکس هم اختیاری است. خروجی PNG است و دوباره با JPEG فشرده نمی‌شود.', textAlign: TextAlign.center))),
      const SizedBox(height:12),
      const Text('نوع کادر کراپ', style: TextStyle(fontWeight:FontWeight.bold)),
      DropdownButtonFormField<int>(
        value:preset, decoration:const InputDecoration(border:OutlineInputBorder()),
        items:List.generate(labels.length,(i)=>DropdownMenuItem(value:i,child:Text(labels[i]))),
        onChanged:busy?null:(v)=>setState(()=>preset=v??0)),
      const SizedBox(height:12),
      const Text('قاب دور عکس', style: TextStyle(fontWeight:FontWeight.bold)),
      Wrap(spacing:7, children:List.generate(frameLabels.length,(i)=>ChoiceChip(
        label:Text(frameLabels[i]),
        avatar:i==0?const Icon(Icons.crop_free,size:16):CircleAvatar(backgroundColor:Color(frameColors[i]),radius:8),
        selected:frame==i, onSelected:busy?null:(_)=>setState(()=>frame=i)))),
      if(frame>0) ...[
        Text('ضخامت قاب: ' + thickness.toString()),
        Slider(value:thickness.toDouble(),min:1,max:6,divisions:5,onChanged:busy?null:(v)=>setState(()=>thickness=v.round())),
      ],
      const SizedBox(height:12),
      FilledButton.icon(onPressed:busy?null:choose, icon:const Icon(Icons.photo_library_outlined), label:Text(busy?'در حال پردازش':'انتخاب چند عکس از گالری')),
      if(busy) ...[
        const SizedBox(height:12), LinearProgressIndicator(value:total==0?null:done/total),
        Text('پردازش ' + done.toString() + ' از ' + total.toString(), textAlign:TextAlign.center),
      ],
      if(outputs.isNotEmpty) ...[
        const SizedBox(height:14),
        Text('خروجی‌های آماده: ' + outputs.length.toString(), style:const TextStyle(fontWeight:FontWeight.bold)),
        for(final item in outputs) Card(child:ListTile(
          leading:SizedBox(width:58,height:58,child:Image.memory(item.bytes,fit:BoxFit.cover)),
          title:Text(item.name,maxLines:1,overflow:TextOverflow.ellipsis),
          subtitle:Text(item.width.toString() + ' × ' + item.height.toString() + ' پیکسل • ' + (item.framed?'با قاب':'بدون قاب')))),
        FilledButton.icon(onPressed:busy?null:saveAll,icon:const Icon(Icons.save_alt),label:const Text('ذخیره همه عکس‌ها')),
        OutlinedButton.icon(onPressed:busy?null:shareAll,icon:const Icon(Icons.share),label:const Text('اشتراک‌گذاری همه عکس‌ها')),
        TextButton(onPressed:busy?null:()=>setState(()=>outputs.clear()),child:const Text('پاک‌کردن نتایج')),
      ],
    ]),
  );
}

class _CropOutput {
  const _CropOutput(this.name,this.bytes,this.width,this.height,this.framed);
  final String name;
  final Uint8List bytes;
  final int width,height;
  final bool framed;
}
