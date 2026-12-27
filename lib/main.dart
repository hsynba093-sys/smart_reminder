import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const String projectId = 'pymtscppjmroteddosub';
  await Supabase.initialize(
    url: 'https://$projectId.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InB5bXRzY3Bwam1yb3RlZGRvc3ViIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTgzNTc3MDksImV4cCI6MjExMzkzMzcwOX0.ZShROLEdUAfy2UAIzWm-MWVaK07FEHBBWT82uc9i-_c',
  );

  tz.initializeTimeZones();
  final int offsetHours = DateTime.now().timeZoneOffset.inHours;
  final String locationName = offsetHours == 3 ? 'Asia/Baghdad' : 'UTC';
  tz.setLocalLocation(tz.getLocation(locationName));

  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);

  await notificationsPlugin.initialize(settings: initSettings);

  runApp(const SmartReminderApp());
}

class SmartReminderApp extends StatelessWidget {
  const SmartReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'منبه الملاحظات الذكي',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: session != null ? const HomeScreen() : const AuthScreen(),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = false;
  bool _isLoading = false;

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال بريد إلكتروني صحيح وكلمة مرور من 6 أحرف على الأقل'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      if (_isLogin) {
        await supabase.auth.signInWithPassword(email: email, password: password);
      } else {
        await supabase.auth.signUp(email: email, password: password);
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: ${e.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر الاتصال بالسحابة، تحقق من الإنترنت')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.cloud_done_rounded, size: 80, color: Colors.teal),
              const SizedBox(height: 16),
              Text(
                _isLogin ? 'تسجيل الدخول السحابي' : 'إنشاء حساب جديد',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'احفظ تنبيهاتك وملاحظاتك بأمان واستعدها على أي جهاز',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور (6 أحرف أو أكثر)',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isLoading ? null : _submit,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_isLogin ? 'دخول' : 'إنشاء الحساب والدخول', style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(
                  _isLogin
                      ? 'ليس لديك حساب؟ أنشئ حساباً جديداً الآن'
                      : 'لديك حساب بالفعل؟ سجّل الدخول',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReminderItem {
  final int id;
  final String title;
  final DateTime dateTime;

  ReminderItem({required this.id, required this.title, required this.dateTime});

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dateTime': dateTime.toIso8601String(),
      };

  factory ReminderItem.fromJson(Map<String, dynamic> json) => ReminderItem(
        id: json['id'],
        title: json['title'],
        dateTime: DateTime.parse(json['dateTime']),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ReminderItem> _reminders = [];
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _loadAndSyncReminders();
  }

  Future<void> _requestPermissions() async {
    final androidImplementation =
        notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.requestNotificationsPermission();
    await androidImplementation?.requestExactAlarmsPermission();
  }

  Future<void> _loadAndSyncReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final String? localData = prefs.getString('reminders_list');
    if (localData != null) {
      final List<dynamic> decoded = jsonDecode(localData);
      setState(() {
        _reminders = decoded.map((e) => ReminderItem.fromJson(e)).toList();
      });
    }

    setState(() => _isSyncing = true);
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        final response = await supabase
            .from('reminders')
            .select()
            .eq('user_id', userId)
            .order('date_time', ascending: true);

        final List<ReminderItem> cloudReminders = (response as List)
            .map((row) => ReminderItem(
                  id: row['id'] as int,
                  title: row['title'] as String,
                  dateTime: DateTime.parse(row['date_time']).toLocal(),
                ))
            .toList();

        setState(() {
          _reminders = cloudReminders;
        });
        await _saveLocalReminders();

        for (final item in cloudReminders) {
          if (item.dateTime.isAfter(DateTime.now())) {
            await _scheduleNotification(item);
          }
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _saveLocalReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded =
        jsonEncode(_reminders.map((e) => e.toJson()).toList());
    await prefs.setString('reminders_list', encoded);
  }

  Future<void> _scheduleNotification(ReminderItem item) async {
    final Duration delay = item.dateTime.difference(DateTime.now());
    if (delay.isNegative) return;

    final tz.TZDateTime scheduledDate =
        tz.TZDateTime.now(tz.local).add(delay);

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'smart_reminders_channel_v2',
      'التنبيهات الذكية',
      channelDescription: 'قناة إشعارات الملاحظات والتذكيرات',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      fullScreenIntent: true,
    );

    const NotificationDetails details =
        NotificationDetails(android: androidDetails);

    await notificationsPlugin.zonedSchedule(
      id: item.id,
      title: 'تذكير: ${item.title}',
      body: 'حان الآن موعد: ${item.title}',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> _addReminder(String title, DateTime dateTime) async {
    final id = DateTime.now().millisecondsSinceEpoch.remainder(1000000);
    final newItem = ReminderItem(id: id, title: title, dateTime: dateTime);

    await _scheduleNotification(newItem);

    setState(() {
      _reminders.add(newItem);
      _reminders.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
    await _saveLocalReminders();

    try {
      final supabase = Supabase.instance.client;
      await supabase.from('reminders').insert({
        'id': newItem.id,
        'user_id': supabase.auth.currentUser!.id,
        'title': newItem.title,
        'date_time': newItem.dateTime.toUtc().toIso8601String(),
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم الحفظ محلياً (سيتم الرفع عند توفر الإنترنت)')),
      );
    }
  }

  Future<void> _deleteReminder(int index) async {
    final item = _reminders[index];
    await notificationsPlugin.cancel(id: item.id);
    setState(() {
      _reminders.removeAt(index);
    });
    await _saveLocalReminders();

    try {
      await Supabase.instance.client
          .from('reminders')
          .delete()
          .eq('id', item.id);
    } catch (_) {}
  }

  Future<void> _signOut() async {
    await notificationsPlugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('reminders_list');
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  void _showAddDialog() {
    final titleController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(minutes: 2));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'إضافة تذكير سحابي جديد',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'اسم الموضوع (مثلاً: أخذ الدواء)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.access_time),
                label: Text(
                  intl.DateFormat('yyyy/MM/dd  -  hh:mm a', 'ar')
                      .format(selectedDate),
                ),
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date == null) return;

                  if (!context.mounted) return;
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(selectedDate),
                  );
                  if (time == null) return;

                  setModalState(() {
                    selectedDate = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time.hour,
                      time.minute,
                    );
                  });
                },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  if (titleController.text.trim().isEmpty) return;
                  if (selectedDate.isBefore(DateTime.now())) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('يرجى اختيار وقت في المستقبل')),
                    );
                    return;
                  }
                  _addReminder(titleController.text.trim(), selectedDate);
                  Navigator.pop(context);
                },
                child: const Text('حفظ ومزامنة الإشعار'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التنبيهات الذكية السحابية'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        leading: IconButton(
          icon: _isSyncing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cloud_sync_outlined),
          tooltip: 'مزامنة سحابية',
          onPressed: _loadAndSyncReminders,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'تسجيل الخروج',
            onPressed: _signOut,
          ),
        ],
      ),
      body: _reminders.isEmpty
          ? const Center(
              child: Text(
                'لا توجد تنبيهات حالياً\nاضغط على (+) لإضافة تذكير محفوظ بالسحابة',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _reminders.length,
              itemBuilder: (context, index) {
                final item = _reminders[index];
                final isPast = item.dateTime.isBefore(DateTime.now());
                return Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.notifications_active,
                      color: isPast ? Colors.grey : Colors.teal,
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        decoration: isPast ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text(
                      intl.DateFormat('yyyy/MM/dd  -  hh:mm a', 'ar')
                          .format(item.dateTime),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _deleteReminder(index),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: const Text('تذكير جديد'),
      ),
    );
  }
}
