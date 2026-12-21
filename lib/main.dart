import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TajMahalSmsApp());
}

class TajMahalSmsApp extends StatelessWidget {
  const TajMahalSmsApp({super.key});

  static const Color brand = Color(0xFF167C68);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TAJ MAHAL SMS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: brand),
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF18332E),
          centerTitle: false,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;

  static const pages = [
    ('داشبورد', Icons.dashboard_outlined),
    ('مخاطبان', Icons.people_alt_outlined),
    ('ارسال پیامک', Icons.sms_outlined),
    ('گزارش‌ها', Icons.analytics_outlined),
    ('تنظیمات', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final current = pages[selectedIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TAJ MAHAL SMS', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5)),
            Text('سامانه مدیریت پیامک املاک تاج محل', style: TextStyle(fontSize: 11, color: Colors.black54)),
          ],
        ),
      ),
      body: SafeArea(
        child: selectedIndex == 0 ? const DashboardView() : SectionView(title: current.$1, icon: current.$2),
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
}

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF167C68), Color(0xFF35A58D)]),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('پنل پیامکی تاج محل', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('مدیریت مخاطبان و ارتباط هوشمند با مشتریان', style: TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('نمای کلی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        const Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            StatCard(label: 'کل مخاطبان', value: '۰', icon: Icons.people_outline),
            StatCard(label: 'کمپین‌ها', value: '۰', icon: Icons.campaign_outlined),
            StatCard(label: 'پیامک‌های ارسال‌شده', value: '۰', icon: Icons.send_outlined),
            StatCard(label: 'ارسال ناموفق', value: '۰', icon: Icons.error_outline),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('شروع کار', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                const Text('برای فعال‌شدن ارسال واقعی، ابتدا مخاطبان را ثبت کنید و سپس اطلاعات سرویس‌دهنده پیامکی را در تنظیمات وارد کنید.'),
                const SizedBox(height: 12),
                Row(children: [Icon(Icons.shield_outlined, color: TajMahalSmsApp.brand), const SizedBox(width: 8), Expanded(child: Text('اطلاعات محرمانه اتصال خارج از کد برنامه نگهداری می‌شود.', style: TextStyle(color: Colors.black54, fontSize: 12)))])
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width - 42) / 2,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: TajMahalSmsApp.brand),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        ),
      ),
    );
  }
}

class SectionView extends StatelessWidget {
  const SectionView({super.key, required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 48, color: TajMahalSmsApp.brand),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('این بخش در مرحله توسعه تکمیل می‌شود.', style: TextStyle(color: Colors.black54)),
    ]),
  );
}
