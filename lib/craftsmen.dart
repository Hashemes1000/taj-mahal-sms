import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OutgoingCall {
  const _OutgoingCall({this.number, this.timestamp, this.duration});
  final String? number;
  final int? timestamp;
  final int? duration;
}

class CraftsmenPage extends StatefulWidget {
  const CraftsmenPage({super.key, required this.contacts});
  final List<Map<String, dynamic>> contacts;
  @override
  State<CraftsmenPage> createState() => _CraftsmenPageState();
}

class _CraftsmenPageState extends State<CraftsmenPage> with WidgetsBindingObserver {
  List<_OutgoingCall> calls = [];
  final Map<String, Map<String, String>> profiles = {};
  bool loading = false;
  String query = '';
  static const profileKey = 'taj_mahal_craftsman_profiles';

  String norm(String value) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < 10; i++) {
      value = value.replaceAll(fa[i], i.toString()).replaceAll(ar[i], i.toString());
    }
    var digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0098')) digits = digits.substring(4);
    else if (digits.startsWith('98') && digits.length >= 12) digits = digits.substring(2);
    if (digits.length == 10 && digits.startsWith('9')) digits = '0' + digits;
    return digits;
  }
  String personId(Map<String, dynamic> p) => p['id']?.toString() ?? (p['phones'] as List? ?? const []).join('_');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadProfiles();
    WidgetsBinding.instance.addPostFrameCallback((_) => loadCalls());
  }

  @override
  void didUpdateWidget(covariant CraftsmenPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contacts.length != widget.contacts.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !loading) loadCalls();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && !loading) loadCalls();
  }

  Future<void> loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(profileKey);
    if (raw == null || !mounted) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        for (final entry in decoded.entries) {
          profiles[entry.key] = Map<String, String>.from(entry.value as Map);
        }
      });
    } catch (_) {}
  }

  Future<void> editProfile(Map<String, dynamic> person) async {
    final id = personId(person);
    final old = profiles[id] ?? <String, String>{};
    final keys = ['specialty', 'region', 'outcome', 'followup', 'note', 'files', 'clients', 'deals'];
    final labels = ['تخصص و حوزه فعالیت', 'منطقه کاری', 'نتیجه آخرین تماس / همکاری', 'زمان پیگیری بعدی', 'یادداشت مکالمه', 'تعداد فایل معرفی‌شده', 'تعداد مشتری معرفی‌شده', 'تعداد معامله'];
    final controllers = <TextEditingController>[
      for (final key in keys) TextEditingController(text: old[key] ?? (key == 'files' || key == 'clients' || key == 'deals' ? '0' : '')),
    ];
    final saved = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text('پرونده ' + (person['name']?.toString() ?? 'کاسب')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < keys.length; i++)
          TextField(controller: controllers[i],
            keyboardType: i >= 5 ? TextInputType.number : TextInputType.text,
            minLines: i == 4 ? 2 : 1, maxLines: i == 4 ? 4 : 1,
            decoration: InputDecoration(labelText: labels[i])),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ذخیره پرونده')),
      ],
    ));
    if (saved == true) {
      profiles[id] = {for (var i = 0; i < keys.length; i++) keys[i]: controllers[i].text.trim()};
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(profileKey, jsonEncode(profiles));
      if (mounted) setState(() {});
    }
    for (final c in controllers) { c.dispose(); }
  }

  Future<void> loadCalls() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      final permission = await Permission.phone.request();
      if (!permission.isGranted) {
        notice('برای شمارش تماس‌های خروجی، مجوز سابقه تماس لازم است.');
        return;
      }
      const channel = MethodChannel('com.tajmahal.studio/call_log');
      final raw = await channel.invokeMethod<List<dynamic>>('outgoingCalls');
      final allowedNumbers = widget.contacts
          .where((p) => (p['categories'] as List? ?? const []).map((e) => e.toString()).contains('کاسب'))
          .expand((p) => (p['phones'] as List? ?? const []).map((n) => norm(n.toString())))
          .where((n) => n.isNotEmpty).toSet();
      final unique = <String, _OutgoingCall>{};
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('taj_mahal_craftsman_outgoing_calls');
      if (stored != null) {
        try {
          for (final item in jsonDecode(stored) as List<dynamic>) {
            final map = Map<String, dynamic>.from(item as Map);
            final entry = _OutgoingCall(
              number: map['number']?.toString(),
              timestamp: (map['timestamp'] as num?)?.toInt(),
              duration: (map['duration'] as num?)?.toInt(),
            );
            final key = norm(entry.number ?? '') + '|' + (entry.timestamp ?? 0).toString() + '|' + (entry.duration ?? 0).toString();
            unique[key] = entry;
          }
        } catch (_) {}
      }
      for (final item in raw ?? const []) {
        final map = Map<String, dynamic>.from(item as Map);
        final entry = _OutgoingCall(
          number: map['number']?.toString(),
          timestamp: (map['timestamp'] as num?)?.toInt(),
          duration: (map['duration'] as num?)?.toInt(),
        );
        if (!allowedNumbers.contains(norm(entry.number ?? ''))) continue;
        final key = norm(entry.number ?? '') + '|' + (entry.timestamp ?? 0).toString() + '|' + (entry.duration ?? 0).toString();
        unique[key] = entry;
      }
      final merged = unique.values.toList()
        ..sort((a, b) => (b.timestamp ?? 0).compareTo(a.timestamp ?? 0));
      await prefs.setString('taj_mahal_craftsman_outgoing_calls', jsonEncode(merged.map((c) => {
        'number': c.number, 'timestamp': c.timestamp, 'duration': c.duration,
      }).toList()));
      if (!mounted) return;
      setState(() { calls = merged; });
    } catch (error) {
      notice('خواندن سابقه تماس ممکن نشد: ' + error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void notice(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  List<Map<String, dynamic>> get craftsmen => widget.contacts
      .where((p) => (p['categories'] as List? ?? const []).map((e) => e.toString()).contains('کاسب'))
      .where((p) {
        if (query.trim().isEmpty) return true;
        return (p['name']?.toString() ?? '').contains(query.trim()) ||
            (p['phones'] as List? ?? const []).join(' ').contains(query.trim());
      }).toList();

  List<_OutgoingCall> callsFor(Map<String, dynamic> p) {
    final numbers = (p['phones'] as List? ?? const []).map((e) => norm(e.toString())).where((e) => e.isNotEmpty).toSet();
    return calls.where((c) => numbers.contains(norm(c.number ?? ''))).toList();
  }

  String dateOf(_OutgoingCall c) {
    final d = DateTime.fromMillisecondsSinceEpoch(c.timestamp ?? 0).toLocal();
    return d.year.toString() + '/' + d.month.toString().padLeft(2, '0') + '/' +
      d.day.toString().padLeft(2, '0') + '  ' + d.hour.toString().padLeft(2, '0') + ':' +
      d.minute.toString().padLeft(2, '0');
  }

  Widget stat(String label, int value) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 44) / 2,
    child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(value.toString(), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54))],
    ))),
  );

  @override
  Widget build(BuildContext context) {
    final people = craftsmen;
    final now = DateTime.now();
    final matchedCalls = people.expand((p) => callsFor(p)).toList();
    int today = 0, week = 0, month = 0;
    for (final c in matchedCalls) {
      if (c.timestamp == null) continue;
      final d = DateTime.fromMillisecondsSinceEpoch(c.timestamp!).toLocal();
      if (d.year == now.year && d.month == now.month && d.day == now.day) today++;
      if (now.difference(d).inDays < 7) week++;
      if (d.year == now.year && d.month == now.month) month++;
    }
    final total = matchedCalls.length;
    final followups = people.where((p) => (profiles[personId(p)]?['followup'] ?? '').trim().isNotEmpty).toList();
    final gold = people.where((p) {
      final profile = profiles[personId(p)] ?? const <String, String>{};
      return (int.tryParse(profile['deals'] ?? '0') ?? 0) > 0 ||
        (int.tryParse(profile['files'] ?? '0') ?? 0) >= 3 ||
        (int.tryParse(profile['clients'] ?? '0') ?? 0) >= 3;
    }).length;

    return ListView(padding: const EdgeInsets.all(14), children: [
      Row(children: [
        const Expanded(child: Text('دفتر کاسب‌ها', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        IconButton(onPressed: loading ? null : loadCalls,
          icon: loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.refresh)),
      ]),
      const Text('هر مخاطبی که نام یا عنوان شغلی او شامل «کاسب» باشد، خودکار وارد این فهرست می‌شود.',
        style: TextStyle(fontSize: 12, color: Colors.black54)),
      const SizedBox(height: 12),
      TextField(onChanged: (v) => setState(() => query = v),
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'جست‌وجوی کاسب یا شماره', filled: true, border: OutlineInputBorder())),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        stat('تماس‌های امروز', today), stat('۷ روز اخیر', week), stat('این ماه', month), stat('کاسب‌های ارزشمند', gold),
      ]),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        const Icon(Icons.call_made, color: Color(0xFF167C68), size: 28),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('مجموع تماس‌های خروجی با کاسب‌ها', style: TextStyle(fontSize: 12, color: Colors.black54)),
          Text(total.toString(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ])),
        Text(people.length.toString() + ' کاسب', style: const TextStyle(fontWeight: FontWeight.w700)),
      ]))),
      if (followups.isNotEmpty)
        Card(child: ExpansionTile(
          leading: const Icon(Icons.event_note, color: Color(0xFF167C68)),
          title: const Text('پیگیری‌های برنامه‌ریزی‌شده'),
          subtitle: Text(followups.length.toString() + ' کاسب نیازمند پیگیری'),
          children: followups.map((p) {
            final profile = profiles[personId(p)] ?? const <String, String>{};
            return ListTile(
              title: Text(p['name']?.toString() ?? 'کاسب'),
              subtitle: Text(profile['followup'] ?? ''),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: () => editProfile(p),
            );
          }).toList(),
        )),
      if (people.isEmpty)
        const Padding(padding: EdgeInsets.all(28), child: Text('کاسب برچسب‌خورده‌ای در مخاطبین پیدا نشد.', textAlign: TextAlign.center))
      else
        ...people.map((p) {
          final ownCalls = callsFor(p);
          final last = ownCalls.isEmpty ? null : ownCalls.first;
          final profile = profiles[personId(p)] ?? const <String, String>{};
          final isGold = (int.tryParse(profile['deals'] ?? '0') ?? 0) > 0 ||
            (int.tryParse(profile['files'] ?? '0') ?? 0) >= 3 ||
            (int.tryParse(profile['clients'] ?? '0') ?? 0) >= 3;
          final phones = (p['phones'] as List? ?? const []).join('، ');
          return Card(child: ExpansionTile(
            leading: CircleAvatar(backgroundColor: isGold ? const Color(0xFFFFF0C2) : null,
              child: Icon(isGold ? Icons.workspace_premium : Icons.storefront_outlined,
                color: isGold ? const Color(0xFF9A6B12) : null)),
            title: Text(p['name']?.toString() ?? 'بدون نام', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(phones + '\nتماس خروجی: ' + ownCalls.length.toString() +
              ' | آخرین تماس: ' + (last == null ? 'ثبت نشده' : dateOf(last)) +
              '\n' + (profile['specialty'] ?? 'تخصص ثبت نشده') + ' • ' + (profile['region'] ?? 'منطقه ثبت نشده')),
            children: [
              ListTile(leading: const Icon(Icons.edit_note), title: const Text('پرونده، تخصص، نتیجه تماس و پیگیری'),
                onTap: () => editProfile(p)),
              if ((profile['outcome'] ?? '').isNotEmpty) ListTile(title: const Text('نتیجه آخرین همکاری'), subtitle: Text(profile['outcome']!)),
              if ((profile['followup'] ?? '').isNotEmpty) ListTile(leading: const Icon(Icons.event), title: const Text('پیگیری بعدی'), subtitle: Text(profile['followup']!)),
              if ((profile['note'] ?? '').isNotEmpty) ListTile(title: const Text('یادداشت مکالمه'), subtitle: Text(profile['note']!)),
              ListTile(title: const Text('معرفی‌ها و معاملات'),
                subtitle: Text('فایل: ' + (profile['files'] ?? '0') + ' | مشتری: ' + (profile['clients'] ?? '0') + ' | معامله: ' + (profile['deals'] ?? '0'))),
              if (ownCalls.isEmpty) const ListTile(title: Text('تماس خروجی ثبت‌شده‌ای برای این شماره پیدا نشد.'))
              else ...ownCalls.map((c) => ListTile(dense: true,
                leading: const Icon(Icons.call_made, color: Color(0xFF167C68)),
                title: Text(dateOf(c)), subtitle: Text('مدت تماس: ' + (c.duration ?? 0).toString() + ' ثانیه'))),
            ],
          ));
        }),
      const SizedBox(height: 12),
      const Text('فقط تماس‌های خروجی سیم‌کارت که در سابقه تماس اندروید ثبت شده‌اند شمرده می‌شوند. تماس‌های اینترنتی ممکن است قابل شمارش نباشند.',
        style: TextStyle(fontSize: 11, color: Colors.black54)),
    ]);
  }
}
