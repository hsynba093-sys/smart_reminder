import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة المناطق الزمنية وضبط التوقيت تلقائياً حسب ساعة هاتف المستخدم
  tz.initializeTimeZones();
  final int offsetHours = DateTime.now().timeZoneOffset.inHours;
  final String locationName = offsetHours == 3 ? 'Asia/Baghdad' : 'UTC';
  tz.setLocalLocation(tz.getLocation(locationName));

  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);

  await notificationsPlugin.initialize(initSettings);

  runApp(const SmartReminderApp());
}

class SmartReminderApp extends StatelessWidget {
  const SmartReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'منبه الملاحظات',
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
      home: const HomeScreen(),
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

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _loadReminders();
  }

  Future<void> _requestPermissions() async {
    final androidImplementation =
        notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.requestNotificationsPermission();
    await androidImplementation?.requestExactAlarmsPermission();
  }

  Future<void> _loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('reminders_list');
    if (data != null) {
      final List<dynamic> decoded = jsonDecode(data);
      setState(() {
        _reminders = decoded.map((e) => ReminderItem.fromJson(e)).toList();
      });
    }
  }

  Future<void> _saveReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded =
        jsonEncode(_reminders.map((e) => e.toJson()).toList());
    await prefs.setString('reminders_list', encoded);
  }

  Future<void> _scheduleNotification(ReminderItem item) async {
    // حساب الفرق الزمني بدقة بناءً على ساعة الهاتف الحالية
    final Duration delay = item.dateTime.difference(DateTime.now());
    final tz.TZDateTime scheduledDate =
        tz.TZDateTime.now(tz.local).add(delay);

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'smart_reminders_channel',
      'التنبيهات الذكية',
      channelDescription: 'قناة إشعارات الملاحظات والتذكيرات',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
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
    final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    final newItem = ReminderItem(id: id, title: title, dateTime: dateTime);

    await _scheduleNotification(newItem);

    setState(() {
      _reminders.add(newItem);
      _reminders.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
    await _saveReminders();
  }

  Future<void> _deleteReminder(int index) async {
    final item = _reminders[index];
    await notificationsPlugin.cancel(id: item.id);
    setState(() {
      _reminders.removeAt(index);
    });
    await _saveReminders();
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
                'إضافة تذكير جديد',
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
                child: const Text('حفظ وجدولة الإشعار'),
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
        title: const Text('التنبيهات الذكية'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: _reminders.isEmpty
          ? const Center(
              child: Text(
                'لا توجد تنبيهات حالياً\nاضغط على (+) لإضافة تذكير جديد',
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
