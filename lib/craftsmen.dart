import 'package:call_log/call_log.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class CraftsmenPage extends StatefulWidget {
  const CraftsmenPage({super.key, required this.contacts});
  final List<Map<String, dynamic>> contacts;
  @override State<CraftsmenPage> createState() => _CraftsmenPageState();
}

class _CraftsmenPageState extends State<CraftsmenPage> {
  List<CallLogEntry> _outgoing = [];
  bool _loading = false;
  String _query = '';
  String _normal(String value) => value.replaceAll(RegExp(r'[^0-9+]'), '');

  Future<void> _loadCalls() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final status = await Permission.phone.request();
      if (!status.isGranted) { _notice('برای شمارش تماس‌های خروجی، مجوز سابقه تماس لازم است.'); return; }
      final entries = await CallLog.get();
      final unique = <String, CallLogEntry>{};
      for (final entry in entries) {
        if (entry.callType != CallType.outgoing) continue;
        final key = '${_normal(entry.number ?? '')}|${entry.timestamp ?? 0}|${entry.duration ?? 0}';
        unique[key] = entry;
      }
      if (!mounted) return;
      setState(() { _outgoing = unique.values.toList()..sort((a,b) => (b.timestamp ?? 0).compareTo(a.timestamp ?? 0)); });
    } catch (error) { _notice('خواندن سابقه تماس ممکن نشد: $error'); }
    finally { if (mounted) setState(() => _loading = false); }
  }
  void _notice(String value) { if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value))); }
  List<Map<String, dynamic>> get _craftsmen => widget.contacts.where((c) => (c['categories'] as List? ?? const []).map((e) => e.toString()).contains('کاسب')).where((c) {
    final q = _query.trim(); if (q.isEmpty) return true;
    return (c['name']?.toString() ?? '').contains(q) || (c['phones'] as List? ?? const []).join(' ').contains(q);
  }).toList();
  List<CallLogEntry> _callsFor(Map<String,dynamic> c) {
    final nums = (c['phones'] as List? ?? const []).map((e) => _normal(e.toString())).where((e) => e.isNotEmpty).toSet();
    return _outgoing.where((call) => nums.contains(_normal(call.number ?? ''))).toList();
  }
  String _date(CallLogEntry call) {
    final d = DateTime.fromMillisecondsSinceEpoch(call.timestamp ?? 0).toLocal();
    return '${d.year}/${d.month.toString().padLeft(2,'0')}/${d.day.toString().padLeft(2,'0')}  ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
  }
  @override void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _loadCalls()); }
  @override Widget build(BuildContext context) {
    final people = _craftsmen;
    final total = people.fold<int>(0, (sum, p) => sum + _callsFor(p).length);
    return ListView(padding: const EdgeInsets.all(14), children: [
      Row(children: [const Expanded(child: Text('دفتر کاسب‌ها', style: TextStyle(fontSize:20,fontWeight:FontWeight.w800))), IconButton(onPressed:_loading ? null : _loadCalls, icon:_loading ? const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.refresh), tooltip:'به‌روزرسانی تماس‌ها')]),
      const Text('مخاطبینی که نام یا عنوان شغلی آن‌ها شامل «کاسب» است، خودکار در این فهرست قرار می‌گیرند.', style:TextStyle(fontSize:12,color:Colors.black54)),
      const SizedBox(height:12),
      TextField(onChanged:(v)=>setState(()=>_query=v), decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'جست‌وجوی کاسب یا شماره',filled:true,border:OutlineInputBorder())),
      const SizedBox(height:12),
      Card(child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[const Icon(Icons.call_made,color:Color(0xFF167C68),size:28),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('مجموع تماس‌های خروجی ثبت‌شده',style:TextStyle(fontSize:12,color:Colors.black54)),Text('$total',style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold))])),Text('${people.length} کاسب',style:const TextStyle(fontWeight:FontWeight.w700))]))),
      if (people.isEmpty) const Padding(padding:EdgeInsets.all(28),child:Text('کاسب برچسب‌خورده‌ای در مخاطبین پیدا نشد.',textAlign:TextAlign.center))
      else ...people.map((p) { final calls=_callsFor(p); final last=calls.isEmpty?null:calls.first; final phones=(p['phones'] as List? ?? const []).join('، '); return Card(child:ExpansionTile(leading:const CircleAvatar(child:Icon(Icons.storefront_outlined)),title:Text(p['name']?.toString() ?? 'بدون نام',style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text('$phones\nتماس خروجی: ${calls.length}  |  آخرین تماس: ${last == null ? 'ثبت نشده' : _date(last)}'),children:[if(calls.isEmpty) const ListTile(title:Text('تماس خروجی ثبت‌شده‌ای برای این شماره پیدا نشد.')) else ...calls.map((call)=>ListTile(dense:true,leading:const Icon(Icons.call_made,color:Color(0xFF167C68)),title:Text(_date(call)),subtitle:Text('مدت تماس: ${call.duration ?? 0} ثانیه')))])); }),
      const SizedBox(height:12),
      const Text('آمار از سابقه تماس اندروید خوانده می‌شود؛ فقط تماس‌های خروجی سیم‌کارت شمرده می‌شوند. تماس‌های اینترنتی ممکن است در سابقه سیستم ثبت نشوند.',style:TextStyle(fontSize:11,color:Colors.black54)),
    ]);
  }
}