import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MessageCenterPage extends StatefulWidget {
  const MessageCenterPage({super.key, required this.contacts});

  final List<Map<String, dynamic>> contacts;

  @override
  State<MessageCenterPage> createState() => _MessageCenterPageState();
}

class _MessageCenterPageState extends State<MessageCenterPage> {
  static const _channels = <String, IconData>{
    'پیامک': Icons.sms_outlined,
    'واتساپ': Icons.chat_bubble_outline,
    'تلگرام': Icons.send_outlined,
    'بله': Icons.forum_outlined,
  };

  final _message = TextEditingController();
  final Set<String> _selectedChannels = {'پیامک'};
  final Set<String> _selectedIds = {};
  String _group = 'همه مخاطبین';
  bool _saving = false;
  String? _lastSaved;

  List<String> get _groups {
    final values = <String>{'همه مخاطبین'};
    for (final contact in widget.contacts) {
      final categories = (contact['categories'] as List? ?? const [])
          .map((item) => item.toString());
      values.addAll(categories);
    }
    return values.toList();
  }

  List<Map<String, dynamic>> get _visibleContacts {
    if (_group == 'همه مخاطبین') return widget.contacts;
    return widget.contacts.where((contact) {
      final categories = (contact['categories'] as List? ?? const [])
          .map((item) => item.toString());
      return categories.contains(_group);
    }).toList();
  }

  int get _selectedCount =>
      _visibleContacts.where((contact) => _selectedIds.contains(contact['id'].toString())).length;

  @override
  void initState() {
    super.initState();
    _selectedIds.addAll(widget.contacts.map((contact) => contact['id'].toString()));
  }

  @override
  void didUpdateWidget(covariant MessageCenterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentIds = widget.contacts.map((contact) => contact['id'].toString()).toSet();
    _selectedIds.removeWhere((id) => !currentIds.contains(id));
    _selectedIds.addAll(currentIds.difference(
      oldWidget.contacts.map((contact) => contact['id'].toString()).toSet(),
    ));
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _toggleAll(bool selected) {
    setState(() {
      for (final contact in _visibleContacts) {
        final id = contact['id'].toString();
        if (selected) {
          _selectedIds.add(id);
        } else {
          _selectedIds.remove(id);
        }
      }
    });
  }

  Future<void> _saveDraft() async {
    if (_message.text.trim().isEmpty) {
      _notice('ابتدا متن پیام را بنویسید.');
      return;
    }
    if (_selectedChannels.isEmpty) {
      _notice('حداقل یک روش ارسال انتخاب کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('taj_mahal_campaign_drafts');
      final drafts = raw == null
          ? <dynamic>[]
          : (jsonDecode(raw) as List<dynamic>);
      drafts.insert(0, {
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'createdAt': DateTime.now().toIso8601String(),
        'message': _message.text.trim(),
        'channels': _selectedChannels.toList(),
        'contactIds': _selectedIds.toList(),
        'group': _group,
        'status': 'draft',
      });
      await prefs.setString('taj_mahal_campaign_drafts', jsonEncode(drafts));
      if (!mounted) return;
      setState(() => _lastSaved = 'پیش‌نویس کمپین ذخیره شد.');
      _notice('پیش‌نویس کمپین با ${_selectedIds.length} گیرنده ذخیره شد.');
    } catch (error) {
      _notice('ذخیره پیش‌نویس انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _notice(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleContacts;
    final allSelected = visible.isNotEmpty &&
        visible.every((contact) => _selectedIds.contains(contact['id'].toString()));
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('مرکز ارسال پیام',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('گیرنده‌ها و روش ارتباط را انتخاب کنید و متن کمپین را آماده کنید.',
            style: TextStyle(color: Colors.black54, fontSize: 12)),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('۱. روش ارسال',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 7,
                  children: [
                    for (final entry in _channels.entries)
                      FilterChip(
                        avatar: Icon(entry.value, size: 18),
                        label: Text(entry.key),
                        selected: _selectedChannels.contains(entry.key),
                        onSelected: (value) => setState(() {
                          if (value) {
                            _selectedChannels.add(entry.key);
                          } else {
                            _selectedChannels.remove(entry.key);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'انتخاب کانال به‌تنهایی ارسال را فعال نمی‌کند؛ اتصال رسمی هر سرویس باید جداگانه تنظیم شود.',
                  style: TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('۲. انتخاب مخاطبین',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  value: _groups.contains(_group) ? _group : 'همه مخاطبین',
                  decoration: const InputDecoration(
                    labelText: 'گروه مخاطبین',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final group in _groups)
                      DropdownMenuItem(value: group, child: Text(group)),
                  ],
                  onChanged: (value) => setState(() => _group = value ?? 'همه مخاطبین'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(allSelected ? 'لغو انتخاب همه' : 'انتخاب همه این گروه'),
                  subtitle: Text('${_selectedCount} نفر از ${visible.length} نفر انتخاب شده‌اند'),
                  value: allSelected,
                  onChanged: (value) => _toggleAll(value ?? false),
                ),
                const Divider(height: 1),
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('در این گروه هنوز مخاطبی وجود ندارد.',
                        textAlign: TextAlign.center),
                  )
                else
                  ...visible.take(80).map((contact) {
                    final id = contact['id'].toString();
                    final name = contact['name']?.toString() ?? 'بدون نام';
                    final phones = (contact['phones'] as List? ?? const [])
                        .map((item) => item.toString()).join('، ');
                    return CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: _selectedIds.contains(id),
                      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(phones, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          _selectedIds.add(id);
                        } else {
                          _selectedIds.remove(id);
                        }
                      }),
                    );
                  }),
                if (visible.length > 80)
                  const Text('برای سبک ماندن صفحه، فقط ۸۰ مخاطب اول نمایش داده شده‌اند؛ انتخاب گروه شامل همه مخاطبین آن گروه است.',
                      style: TextStyle(fontSize: 11, color: Colors.black54)),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('۳. متن پیام',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 9),
                TextField(
                  controller: _message,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 2000,
                  onChanged: (_) => setState(() => _lastSaved = null),
                  decoration: const InputDecoration(
                    hintText: 'متن پیام تبلیغاتی یا اطلاع‌رسانی را بنویسید...',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 6),
                Text('گیرندگان انتخاب‌شده: ${_selectedIds.length} نفر',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        Card(
          color: const Color(0xFFFFF6E5),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Color(0xFF8A641E)),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'ارسال واقعی هنوز فعال نیست. برای پیامک، مشخصات پنل و مستندات API لازم است؛ واتساپ، تلگرام و بله نیز به اتصال رسمی و مجوزهای مربوط نیاز دارند. تا قبل از تنظیم اتصال، این صفحه فقط پیش‌نویس کمپین را ذخیره می‌کند.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF614B27)),
                  ),
                ),
              ],
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _saveDraft,
          icon: _saving
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.save_outlined),
          label: Text(_saving ? 'در حال ذخیره...' : 'ذخیره پیش‌نویس کمپین'),
        ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.send_outlined),
          label: const Text('ارسال گروهی — پس از اتصال سرویس‌ها فعال می‌شود'),
        ),
        if (_lastSaved != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_lastSaved!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.green)),
          ),
      ],
    );
  }
}
