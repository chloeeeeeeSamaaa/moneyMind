import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/journal_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../services/notification_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/image_preview.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notificationService = NotificationService();

  File? _newProfileImage;
  bool _isEditing = false;
  bool _isSaving = false;

  bool _reminderEnabled = false;
  int _reminderHour = 20;
  int _reminderMinute = 0;
  String _currencySymbol = '₱';

  bool? _prefsLoaded;

  static const _currencyOptions = [
    ('₱', 'PHP', 'Philippine Peso'),
    ('RM', 'MYR', 'Malaysian Ringgit'),
    ('\$', 'USD', 'US Dollar'),
    ('S\$', 'SGD', 'Singapore Dollar'),
    ('Rp', 'IDR', 'Indonesian Rupiah'),
    ('฿', 'THB', 'Thai Baht'),
    ('₫', 'VND', 'Vietnamese Dong'),
    ('£', 'GBP', 'British Pound'),
    ('€', 'EUR', 'Euro'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final user = context.read<AuthProvider>().user;
    if (user != null) _nameController.text = user.fullName;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPrefs());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final bool enabled = prefs.getBool(AppConstants.reminderEnabledKey) ?? false;
    final int hour = prefs.getInt(AppConstants.journalReminderHourKey) ?? 20;
    final int minute = prefs.getInt(AppConstants.journalReminderMinuteKey) ?? 0;
    final String currency =
        prefs.getString(AppConstants.currencySymbolKey) ?? '₱';
    if (mounted) {
      setState(() {
        _reminderEnabled = enabled;
        _reminderHour = hour;
        _reminderMinute = minute;
        _currencySymbol = currency;
        _prefsLoaded = true;
      });
    }
  }

  Future<void> _setCurrency(String symbol) async {
    await context.read<CurrencyProvider>().setSymbol(symbol);
    if (mounted) {
      setState(() => _currencySymbol = symbol);
      Navigator.pop(context);
    }
  }

  Future<void> _showEditNameDialog() async {
    final ctrl = TextEditingController(
        text: context.read<AuthProvider>().user?.fullName ?? '');
    final formKey = GlobalKey<FormState>();
    await showDialog(
      context: context,
      builder: (ctx) {
        final colors = ctx.colors;
        return AlertDialog(
          backgroundColor: colors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Display Name',
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  color: colors.textDark)),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: ctrl,
              textCapitalization: TextCapitalization.words,
              autofocus: true,
              style: TextStyle(fontFamily: 'Poppins', color: colors.textDark),
              decoration: InputDecoration(
                hintText: 'Your name',
                filled: true,
                fillColor: colors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppTheme.primary, width: 1.5),
                ),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name cannot be empty' : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel',
                  style: TextStyle(
                      fontFamily: 'Poppins', color: colors.textLight)),
            ),
            TextButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(ctx);
                setState(() => _isSaving = true);
                await context
                    .read<AuthProvider>()
                    .updateProfile(fullName: ctrl.text.trim());
                if (mounted) setState(() => _isSaving = false);
              },
              child: const Text('Save',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );
    ctrl.dispose();
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscureCurrent = true;
    bool obscureNew = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final colors = ctx.colors;
          return AlertDialog(
            backgroundColor: colors.surface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Change Password',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    color: colors.textDark)),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _pwField(
                      ctrl: currentCtrl,
                      label: 'Current password',
                      obscure: obscureCurrent,
                      onToggle: () =>
                          setLocal(() => obscureCurrent = !obscureCurrent),
                      colors: colors,
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Enter current password' : null,
                    ),
                    const SizedBox(height: 12),
                    _pwField(
                      ctrl: newCtrl,
                      label: 'New password',
                      obscure: obscureNew,
                      onToggle: () =>
                          setLocal(() => obscureNew = !obscureNew),
                      colors: colors,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Enter new password';
                        if (v.length < 6) return 'At least 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _pwField(
                      ctrl: confirmCtrl,
                      label: 'Confirm new password',
                      obscure: obscureNew,
                      onToggle: () =>
                          setLocal(() => obscureNew = !obscureNew),
                      colors: colors,
                      validator: (v) => v != newCtrl.text
                          ? 'Passwords do not match'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel',
                    style: TextStyle(
                        fontFamily: 'Poppins', color: colors.textLight)),
              ),
              TextButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  Navigator.pop(ctx);
                  final err = await context
                      .read<AuthProvider>()
                      .changePassword(
                        currentPassword: currentCtrl.text,
                        newPassword: newCtrl.text,
                      );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(err == null
                        ? '✅ Password changed!'
                        : err),
                    backgroundColor:
                        err == null ? AppTheme.success : AppTheme.error,
                  ));
                },
                child: const Text('Update',
                    style: TextStyle(
                        fontFamily: 'Poppins',
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          );
        },
      ),
    );
    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  Widget _pwField({
    required TextEditingController ctrl,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    required AppColors colors,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      style: TextStyle(fontFamily: 'Poppins', color: colors.textDark),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: colors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
        ),
        suffixIcon: IconButton(
          icon: Icon(
              obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: 20,
              color: colors.textLight),
          onPressed: onToggle,
        ),
      ),
      validator: validator,
    );
  }

  void _showCurrencyPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final colors = ctx.colors;
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text('Currency',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: colors.textDark)),
              const SizedBox(height: 16),
              ..._currencyOptions.map((opt) {
                final (symbol, code, name) = opt;
                final isSelected = _currencySymbol == symbol;
                return ListTile(
                  onTap: () => _setCurrency(symbol),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withValues(alpha: 0.12)
                          : colors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(symbol,
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppTheme.primary
                                  : colors.textDark)),
                    ),
                  ),
                  title: Text('$code — $name',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: colors.textDark)),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppTheme.primary, size: 20)
                      : null,
                  contentPadding: EdgeInsets.zero,
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      setState(() => _newProfileImage = File(picked.path));
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.updateProfile(
      fullName: _nameController.text,
      profileImage: _newProfileImage,
    );
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _isEditing = false;
      _newProfileImage = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(success ? 'Profile updated! ✅' : 'Update failed.'),
      backgroundColor: success ? AppTheme.success : AppTheme.error,
    ));
  }

  Future<void> _showXiaomiBatteryDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final bool shown = prefs.getBool('xiaomi_battery_dialog_shown') ?? false;
    if (shown || !mounted) return;
    await prefs.setBool('xiaomi_battery_dialog_shown', true);
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: const [
          Text('⚠️ ', style: TextStyle(fontSize: 20)),
          SizedBox(width: 4),
          Expanded(
            child: Text('Enable Background Reminders',
                style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15)),
          ),
        ]),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Your POCO/Xiaomi device blocks background apps by default. '
                'Do these steps so your reminder actually fires:',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppTheme.textMedium),
              ),
              SizedBox(height: 16),
              _StepTile(number: '1', title: 'Disable Battery Optimization',
                  subtitle: 'Settings → Apps → MoneyMind → Battery Saver\n→ Set to "No restrictions"'),
              SizedBox(height: 12),
              _StepTile(number: '2', title: 'Enable Autostart',
                  subtitle: 'Settings → Apps → MoneyMind → Permissions\n→ Turn on "Autostart"'),
              SizedBox(height: 12),
              _StepTile(number: '3', title: 'Lock App in Recents',
                  subtitle: 'Open Recent Apps → Long press MoneyMind → tap Lock 🔒\nPrevents HyperOS from killing it.'),
              SizedBox(height: 12),
              Text(
                'Without these, HyperOS will kill the reminder when the app is closed.',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
                    color: AppTheme.textLight, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("I'll do it later",
                style: TextStyle(fontFamily: 'Poppins', color: AppTheme.textMedium)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () { Navigator.pop(context); openAppSettings(); },
            child: const Text('Open Settings',
                style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleReminder(bool value) async {
    final authProvider = context.read<AuthProvider>();
    if (value) {
      final String result = await _notificationService.requestPermission();

      if (result == 'denied') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Text('Enable notifications in Settings.'),
            backgroundColor: AppTheme.error,
            action: SnackBarAction(label: 'Settings', textColor: Colors.white,
                onPressed: () => openAppSettings()),
          ));
        }
        return;
      }

      if (result == 'exact_alarm') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Text('Allow "Alarms & Reminders" in Settings for timed reminders.'),
            backgroundColor: AppTheme.warning,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(label: 'Settings', textColor: Colors.white,
                onPressed: () => openAppSettings()),
          ));
        }
        return;
      }

      setState(() => _reminderEnabled = true);

      await _notificationService.scheduleDailyJournalReminder(
        hour: _reminderHour,
        minute: _reminderMinute,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            '✅ Reminder set for ${TimeOfDay(hour: _reminderHour, minute: _reminderMinute).format(context)} daily',
          ),
          backgroundColor: AppTheme.success,
        ));
      }

      await _showXiaomiBatteryDialog();
    } else {
      setState(() => _reminderEnabled = false);
      await _notificationService.cancelNotification(AppConstants.journalNotificationId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Reminder disabled.'),
          backgroundColor: AppTheme.textMedium,
        ));
      }
    }

    // ignore: unawaited_futures
    authProvider.toggleReminder(value);
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppTheme.primary,
            primary: AppTheme.primary,
            onPrimary: Colors.white,
            brightness: Theme.of(ctx).brightness,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;

    setState(() { _reminderHour = picked.hour; _reminderMinute = picked.minute; });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.journalReminderHourKey, picked.hour);
    await prefs.setInt(AppConstants.journalReminderMinuteKey, picked.minute);

    if (_reminderEnabled) {
      await _notificationService.scheduleDailyJournalReminder(
        hour: picked.hour,
        minute: picked.minute,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('✅ Reminder updated to ${picked.format(context)} daily'),
          backgroundColor: AppTheme.success,
        ));
      }
    }
  }

  Future<void> _logout() async {
    final colors = context.colors;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
        content: const Text('Are you sure you want to logout?',
            style: TextStyle(fontFamily: 'Poppins')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: TextStyle(fontFamily: 'Poppins', color: colors.textMedium)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout',
                style: TextStyle(fontFamily: 'Poppins', color: AppTheme.error,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      context.read<TransactionProvider>().clear();
      context.read<GoalProvider>().clear();
      context.read<JournalProvider>().clear();
      context.read<BillProvider>().clear();
      await context.read<AuthProvider>().logout();
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<CurrencyProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final user = context.watch<AuthProvider>().user;
    final transactions = context.watch<TransactionProvider>();
    final goals = context.watch<GoalProvider>();
    final journals = context.watch<JournalProvider>();

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: colors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('My Profile',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                fontSize: 18, color: colors.textDark)),
        actions: [
          TextButton(
            onPressed: () {
              if (_isEditing) { _saveProfile(); } else { setState(() => _isEditing = true); }
            },
            child: Text(
              _isEditing ? 'Save' : 'Edit',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w600,
                  color: _isSaving ? colors.textLight : AppTheme.primary),
            ),
          ),
        ],
      ),
      body: _prefsLoaded == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2.5))
          : SingleChildScrollView(
              child: Column(
                children: [
                  // ── Profile Header ──────────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppTheme.primaryDark, AppTheme.primary, AppTheme.primaryLight],
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(36),
                        bottomRight: Radius.circular(36),
                      ),
                    ),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _isEditing
                              ? _pickImage
                              : () => ImagePreview.show(context, user.profileImage),
                          child: Stack(
                            children: [
                              Container(
                                width: 100, height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 3),
                                  boxShadow: [BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 12, offset: const Offset(0, 6),
                                  )],
                                ),
                                child: ClipOval(
                                  child: _buildProfileImage(user.profileImage),
                                ),
                              ),
                              if (_isEditing)
                                Positioned(
                                  bottom: 0, right: 0,
                                  child: Container(
                                    width: 30, height: 30,
                                    decoration: const BoxDecoration(
                                        color: Colors.white, shape: BoxShape.circle),
                                    child: const Icon(Icons.camera_alt_rounded,
                                        color: AppTheme.primary, size: 16),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (_isEditing)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Form(
                              key: _formKey,
                              child: TextFormField(
                                controller: _nameController,
                                textAlign: TextAlign.center,
                                textCapitalization: TextCapitalization.words,
                                style: const TextStyle(fontFamily: 'Poppins', fontSize: 20,
                                    fontWeight: FontWeight.w700, color: Colors.white),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white.withValues(alpha: 0.15),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty) ? 'Name required' : null,
                              ),
                            ),
                          )
                        else
                          Text(user.fullName,
                              style: const TextStyle(fontFamily: 'Poppins', fontSize: 22,
                                  fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 6),
                        Text(user.email,
                            style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.8))),
                        const SizedBox(height: 6),
                        Text('Member since ${DateFormatter.formatShort(user.createdAt)}',
                            style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.65))),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Stats Row ────────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(child: _statCard(colors, label: 'Transactions',
                            value: '${transactions.transactions.length}',
                            icon: Icons.receipt_long_rounded, color: AppTheme.primary)),
                        const SizedBox(width: 10),
                        Expanded(child: _statCard(colors, label: 'Goals',
                            value: '${goals.goals.length}',
                            icon: Icons.flag_rounded, color: AppTheme.success)),
                        const SizedBox(width: 10),
                        Expanded(child: _statCard(colors, label: 'Journals',
                            value: '${journals.journals.length}',
                            icon: Icons.book_rounded, color: AppTheme.warning)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Savings Summary ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: colors.cardShadow,
                            blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48, height: 48,
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.savings_rounded, color: AppTheme.primary, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Net Savings This Month',
                                    style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                                        color: colors.textMedium)),
                                Text(
                                  CurrencyFormatter.format(transactions.netSavings),
                                  style: TextStyle(fontFamily: 'Poppins', fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: transactions.netSavings >= 0
                                          ? AppTheme.success : AppTheme.error),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Account ──────────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader('Account', colors),
                        const SizedBox(height: 12),
                        _settingsTile(colors,
                          icon: Icons.person_rounded,
                          iconColor: AppTheme.primary,
                          title: 'Display Name',
                          subtitle: user.fullName,
                          trailing: Icon(Icons.chevron_right_rounded,
                              color: colors.textLight),
                          onTap: _showEditNameDialog,
                        ),
                        if (context.read<AuthProvider>().isEmailUser) ...[
                          const SizedBox(height: 8),
                          _settingsTile(colors,
                            icon: Icons.lock_outline_rounded,
                            iconColor: AppTheme.warning,
                            title: 'Change Password',
                            subtitle: 'Update your account password',
                            trailing: Icon(Icons.chevron_right_rounded,
                                color: colors.textLight),
                            onTap: _showChangePasswordDialog,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Preferences ───────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader('Preferences', colors),
                        const SizedBox(height: 12),
                        _settingsTile(colors,
                          icon: Icons.attach_money_rounded,
                          iconColor: AppTheme.success,
                          title: 'Currency',
                          subtitle: () {
                            final o = _currencyOptions.firstWhere(
                              (o) => o.$1 == _currencySymbol,
                              orElse: () => _currencyOptions.first,
                            );
                            return '${o.$1}  —  ${o.$2} ${o.$3}';
                          }(),
                          trailing: Icon(Icons.chevron_right_rounded,
                              color: colors.textLight),
                          onTap: _showCurrencyPicker,
                        ),
                        const SizedBox(height: 8),
                        _settingsTile(colors,
                          icon: themeProvider.isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          iconColor: themeProvider.isDark
                              ? const Color(0xFF6C5CE7)
                              : const Color(0xFFFDAB01),
                          title: 'Dark Mode',
                          subtitle: themeProvider.isDark ? 'On' : 'Off',
                          trailing: Switch(
                            value: themeProvider.isDark,
                            onChanged: (_) => themeProvider.toggle(),
                            activeTrackColor: AppTheme.primary,
                            activeThumbColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Notifications ─────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader('Notifications', colors),
                        const SizedBox(height: 12),
                        _settingsTile(colors,
                          icon: Icons.notifications_rounded,
                          iconColor: AppTheme.primary,
                          title: 'Daily Journal Reminder',
                          subtitle: _reminderEnabled
                              ? 'Set for ${TimeOfDay(hour: _reminderHour, minute: _reminderMinute).format(context)} daily'
                              : 'Get reminded to write daily',
                          trailing: Switch(
                            value: _reminderEnabled,
                            onChanged: _toggleReminder,
                            activeTrackColor: AppTheme.primary,
                            activeThumbColor: Colors.white,
                          ),
                        ),
                        if (_reminderEnabled) ...[
                          const SizedBox(height: 8),
                          _settingsTile(colors,
                            icon: Icons.access_time_rounded,
                            iconColor: AppTheme.accent,
                            title: 'Reminder Time',
                            subtitle: TimeOfDay(hour: _reminderHour,
                                    minute: _reminderMinute)
                                .format(context),
                            trailing: Icon(Icons.chevron_right_rounded,
                                color: colors.textLight),
                            onTap: _pickReminderTime,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── About ─────────────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader('About', colors),
                        const SizedBox(height: 12),
                        _settingsTile(colors,
                          icon: Icons.info_outline_rounded,
                          iconColor: colors.textMedium,
                          title: 'App Version',
                          subtitle: 'MoneyMind v1.0.0',
                          trailing: const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: CustomButton(
                      label: 'Logout',
                      onPressed: _logout,
                      isOutlined: true,
                      color: AppTheme.error,
                      icon: Icons.logout_rounded,
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileImage(String profileImage) {
    if (_newProfileImage != null) {
      return Image.file(_newProfileImage!, fit: BoxFit.cover, width: 100, height: 100);
    }
    if (profileImage.isEmpty) {
      return Container(
        color: Colors.white.withValues(alpha: 0.2),
        child: const Icon(Icons.person_rounded, color: Colors.white, size: 40),
      );
    }
    if (StorageService.isLocalPath(profileImage)) {
      final file = File(profileImage);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover, width: 100, height: 100);
      }
      return Container(
        color: Colors.white.withValues(alpha: 0.2),
        child: const Icon(Icons.person_rounded, color: Colors.white, size: 40),
      );
    }
    return Image.network(
      profileImage,
      fit: BoxFit.cover,
      width: 100,
      height: 100,
      errorBuilder: (_, url, e) => Container(
        color: Colors.white.withValues(alpha: 0.2),
        child: const Icon(Icons.person_rounded, color: Colors.white, size: 40),
      ),
    );
  }

  Widget _statCard(AppColors colors, {required String label, required String value,
      required IconData icon, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: colors.cardShadow, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontFamily: 'Poppins', fontSize: 20,
              fontWeight: FontWeight.w700, color: color)),
          Text(label, style: TextStyle(fontFamily: 'Poppins', fontSize: 11,
              color: colors.textMedium)),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, AppColors colors) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: colors.textDark,
      ),
    );
  }

  Widget _settingsTile(AppColors colors, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: colors.cardShadow, blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                      fontWeight: FontWeight.w600, color: colors.textDark)),
                  Text(subtitle, style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
                      color: colors.textMedium)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  const _StepTile({required this.number, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(8)),
          child: Center(child: Text(number,
              style: const TextStyle(fontFamily: 'Poppins', color: Colors.white,
                  fontWeight: FontWeight.w700, fontSize: 13))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontFamily: 'Poppins', fontSize: 13,
                  fontWeight: FontWeight.w600, color: AppTheme.textDark)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12,
                  color: AppTheme.textMedium, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}
