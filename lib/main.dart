import 'dart:convert';

import 'package:flutter/material.dart';
import 'poster_maker.dart';
import 'crop_studio.dart';
import 'craftsmen.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TajMahalStudioApp());
}

class TajMahalStudioApp extends StatelessWidget {
  const TajMahalStudioApp({super.key});

  static const Color brand = Color(0xFF167C68);

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TAJ MAHAL STUDIO',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: brand),
          scaffoldBackgroundColor: const Color(0xFFF4F7F6),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF18332E),
            elevation: 0,
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: HomePage(),
        ),
      );
}

class ContactRecord {
  const ContactRecord({
    required this.id,
    required this.name,
    required this.phones,
    required this.categories,
  });

  final String id;
  final String name;
  final List<String> phones;
  final List<String> categories;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phones': phones,
        'categories': categories,
      };

  factory ContactRecord.fromMap(Map<String, dynamic> map) => ContactRecord(
        id: map['id'] as String,
        name: map['name'] as String? ?? 'بدون نام',
        phones: (map['phones'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList(),
        categories: (map['categories'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int selectedIndex = 0;
  bool isSyncing = false;
  String selectedCategory = 'همه';
  String searchText = '';
  List<ContactRecord> contacts = [];

  static const categories = ['همه', 'مشتری', 'خرید', 'کاسب', 'مالک'];
  static const pages = [
    ('داشبورد', Icons.dashboard_outlined),
    ('مخاطبان', Icons.people_alt_outlined),
    ('کاسب‌ها', Icons.storefront_outlined),
    ('پوستر ساز', Icons.photo_size_select_actual_outlined),
    ('کراپ عکس‌ها', Icons.crop),
    ('گزارش‌ها', Icons.analytics_outlined),
    ('تنظیمات', Icons.settings_outlined),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadContacts();
  }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed && mounted && !isSyncing) {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('taj_mahal_contacts_sync_enabled') == true) _syncContacts();
    }
  }

  Future<void> _loadContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('taj_mahal_studio_contacts') ?? prefs.getString('taj_mahal_sms_contacts');
    if (raw != null && prefs.getString('taj_mahal_studio_contacts') == null) {
      await prefs.setString('taj_mahal_studio_contacts', raw);
      await prefs.remove('taj_mahal_sms_contacts');
    }
    if (raw == null || !mounted) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      setState(() {
        contacts = decoded
            .map((item) => ContactRecord.fromMap(
                  Map<String, dynamic>.from(item as Map),
                ))
            .toList();
      });
    } catch (_) {
      if (!mounted) return;
      _message('اطلاعات مخاطبین ذخیره‌شده قابل خواندن نیست.');
    }
  }

  Future<void> _saveContacts(List<ContactRecord> value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'taj_mahal_studio_contacts',
      jsonEncode(value.map((contact) => contact.toMap()).toList()),
    );
  }

  String _normalize(String value) => value
      .replaceAll('ي', 'ی')
      .replaceAll('ى', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('\u200c', ' ')
      .toLowerCase();

  List<String> _classify(Contact contact) {
    final searchable = _normalize([
      contact.displayName ?? '',
      ...contact.organizations.map((item) => item.name),
      ...contact.organizations.map((item) => item.jobTitle),
    ].join(' '));

    final result = <String>[];
    if (searchable.contains('مشتری')) result.add('مشتری');
    if (searchable.contains('خرید')) result.add('خرید');
    if (searchable.contains('کاسب')) result.add('کاسب');
    if (searchable.contains('مالک')) result.add('مالک');
    return result;
  }

  Future<void> _syncContacts() async {
    if (isSyncing) return;
    setState(() => isSyncing = true);
    try {
      final permission = await FlutterContacts.permissions
          .request(PermissionType.read);
      if (permission != PermissionStatus.granted) {
        _message('مجوز دسترسی به مخاطبین داده نشد. از تنظیمات گوشی مجوز مخاطبین را فعال کنید.');
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('taj_mahal_contacts_sync_enabled', true);

      final phoneContacts = await FlutterContacts.getAll(
        properties: {
          ContactProperty.name,
          ContactProperty.phone,
          ContactProperty.organization,
        },
      );

      final imported = <ContactRecord>[];
      for (final contact in phoneContacts) {
        final categories = _classify(contact);
        if (categories.isEmpty) continue;
        final numbers = contact.phones
            .map((phone) => phone.number.trim())
            .where((number) => number.isNotEmpty)
            .toSet()
            .toList();
        if (numbers.isEmpty) continue;

        imported.add(ContactRecord(
          id: contact.id ?? numbers.first,
          name: (contact.displayName ?? '').trim().isEmpty
              ? numbers.first
              : contact.displayName!.trim(),
          phones: numbers,
          categories: categories,
        ));
      }

      imported.sort((a, b) => a.name.compareTo(b.name));
      await _saveContacts(imported);
      if (!mounted) return;
      setState(() => contacts = imported);
      _message('دریافت انجام شد: ${imported.length} مخاطب دسته‌بندی‌شده پیدا شد.');
    } catch (error) {
      _message('خطا در خواندن مخاطبین: $error');
    } finally {
      if (mounted) setState(() => isSyncing = false);
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  List<ContactRecord> get filteredContacts {
    final query = _normalize(searchText.trim());
    return contacts.where((contact) {
      final categoryMatches = selectedCategory == 'همه' ||
          contact.categories.contains(selectedCategory);
      final textMatches = query.isEmpty ||
          _normalize(contact.name).contains(query) ||
          contact.phones.any((phone) => _normalize(phone).contains(query));
      return categoryMatches && textMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TAJ MAHAL STUDIO',
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5)),
            Text('استودیوی ارتباطات و تبلیغات املاک تاج محل',
                style: TextStyle(fontSize: 11, color: Colors.black54)),
          ],
        ),
      ),
      body: SafeArea(
        // Keep every tab mounted so changing tabs does not dispose the poster draft.
        child: IndexedStack(
          index: selectedIndex,
          children: [
            DashboardView(
              contactCount: contacts.length,
              onOpenContacts: () => setState(() => selectedIndex = 1),
            ),
            _contactsView(),
            CraftsmenPage(
              contacts: contacts.map((contact) => contact.toMap()).toList(),
            ),
            const PosterMakerPage(),
            const CropStudioPage(),
            SectionView(title: pages[5].$1, icon: pages[5].$2),
            SectionView(title: pages[6].$1, icon: pages[6].$2),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (value) => setState(() => selectedIndex = value),
        destinations: [
          for (final page in pages)
            NavigationDestination(icon: Icon(page.$2), label: page.$1),
        ],
      ),
    );
  }

  Widget _contactsView() {
    final visible = filteredContacts;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isSyncing ? null : _syncContacts,
                  icon: isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: Text(isSyncing
                      ? 'در حال دریافت مخاطبین...'
                      : 'اتصال و دریافت مخاطبین گوشی'),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'فقط مخاطبینی وارد می‌شوند که در نام یا عنوان شغلی آن‌ها «خرید»، «کاسب» یا «مالک» ثبت شده باشد.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: InputDecoration(
                  hintText: 'جست‌وجوی نام یا شماره',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) => setState(() => searchText = value),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(category == 'همه'
                              ? 'همه (${contacts.length})'
                              : '$category (${contacts.where((c) => c.categories.contains(category)).length})'),
                          selected: selectedCategory == category,
                          onSelected: (_) =>
                              setState(() => selectedCategory = category),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.contacts_outlined,
                            size: 52, color: Colors.black38),
                        const SizedBox(height: 12),
                        Text(contacts.isEmpty
                            ? 'هنوز مخاطبی وارد نشده است.'
                            : 'در این گروه مخاطبی پیدا نشد.'),
                        const SizedBox(height: 6),
                        const Text(
                          'دکمه اتصال و دریافت مخاطبین گوشی را بزنید.',
                          style: TextStyle(color: Colors.black54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final contact = visible[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE1F2ED),
                          child: Icon(Icons.person_outline,
                              color: TajMahalStudioApp.brand),
                        ),
                        title: Text(contact.name,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final phone in contact.phones) Text(phone),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 5,
                              children: [
                                for (final category in contact.categories)
                                  Chip(
                                    label: Text(category,
                                        style: const TextStyle(fontSize: 11)),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                  ),
                              ],
                            ),
                          ],
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.contactCount,
    required this.onOpenContacts,
  });

  final int contactCount;
  final VoidCallback onOpenContacts;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [Color(0xFF167C68), Color(0xFF35A58D)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('دستیار کاری تاج محل',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('مدیریت مخاطبین، کاسب‌ها و ساخت پوستر ملک',
                    style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('نمای کلی',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              StatCard(
                  label: 'مخاطبان دسته‌بندی‌شده',
                  value: contactCount.toString(),
                  icon: Icons.people_outline),
              StatCard(label: 'کاسب‌ها', value: contactCount.toString(), icon: Icons.storefront_outlined),
              const StatCard(label: 'پوستر ساز', value: 'آماده', icon: Icons.photo_size_select_actual_outlined),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onOpenContacts,
            icon: const Icon(Icons.contacts_outlined),
            label: const Text('ورود به دفتر مخاطبین'),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'مخاطبین دارای عنوان خرید، کاسب یا مالک به‌صورت خودکار دسته‌بندی می‌شوند. بخش کاسب‌ها تعداد تماس‌های خروجی را از سابقه تماس اندروید می‌خواند.',
              ),
            ),
          ),
        ],
      );
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: (MediaQuery.sizeOf(context).width - 42) / 2,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: TajMahalStudioApp.brand),
                const SizedBox(height: 10),
                Text(value,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text(label,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ),
      );
}

class SectionView extends StatelessWidget {
  const SectionView({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: TajMahalStudioApp.brand),
            const SizedBox(height: 12),
            Text(title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('این بخش در مرحله توسعه تکمیل می‌شود.',
                style: TextStyle(color: Colors.black54)),
          ],
        ),
      );
}
