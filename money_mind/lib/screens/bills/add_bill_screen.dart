import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/bill_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../widgets/cards/bill_card.dart';
import '../../widgets/common/lottie_animation.dart';
import 'bills_screen.dart';

class AddBillScreen extends StatefulWidget {
  final BillModel? existingBill;

  const AddBillScreen({super.key, this.existingBill});

  @override
  State<AddBillScreen> createState() => _AddBillScreenState();
}

class _AddBillScreenState extends State<AddBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool get _isEditing => widget.existingBill != null;

  String _category = 'other';
  int _colorValue = 0xFF6C5CE7;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  bool _isRecurring = true;
  String _recurringType = 'monthly';
  int _reminderDays = 1;
  bool _isSaving = false;

  static const _colorOptions = [
    0xFF6C5CE7,
    0xFF0984E3,
    0xFF00B894,
    0xFFE17055,
    0xFFFDAB33,
    0xFFE84393,
    0xFF00CEC9,
    0xFF636E72,
  ];

  @override
  void initState() {
    super.initState();
    final b = widget.existingBill;
    if (b != null) {
      _nameCtrl.text = b.name;
      _amountCtrl.text = b.amount % 1 == 0
          ? b.amount.toInt().toString()
          : b.amount.toStringAsFixed(2);
      _notesCtrl.text = b.notes;
      _category = b.category;
      _colorValue = b.colorValue;
      _dueDate = b.dueDate;
      _isRecurring = b.isRecurring;
      _recurringType = b.recurringType;
      _reminderDays = b.reminderDays;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;
    final provider = context.read<BillProvider>();

    bool ok;
    if (_isEditing) {
      final updated = widget.existingBill!.copyWith(
        name: _nameCtrl.text.trim(),
        amount: amount,
        dueDate: _dueDate,
        category: _category,
        isRecurring: _isRecurring,
        recurringType: _recurringType,
        reminderDays: _reminderDays,
        notes: _notesCtrl.text.trim(),
        colorValue: _colorValue,
      );
      ok = await provider.updateBill(updated);
    } else {
      final bill = BillModel(
        id: const Uuid().v4(),
        uid: uid,
        name: _nameCtrl.text.trim(),
        amount: amount,
        dueDate: _dueDate,
        category: _category,
        isRecurring: _isRecurring,
        recurringType: _recurringType,
        reminderDays: _reminderDays,
        notes: _notesCtrl.text.trim(),
        colorValue: _colorValue,
        createdAt: DateTime.now(),
      );
      ok = await provider.addBill(bill);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      await _showSuccessDialog();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong. Try again.')),
      );
    }
  }

  Future<void> _showSuccessDialog() async {
    final colors = context.colors;
    final isAdding = !_isEditing;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: colors.surface,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LottieOnce(
                asset: AppAnimations.success,
                width: 130,
                height: 130,
                onComplete: () => Navigator.pop(ctx),
              ),
              const SizedBox(height: 8),
              Text(
                isAdding ? 'Bill Added! 🎉' : 'Changes Saved!',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: colors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAdding
                    ? 'Your bill reminder has been set.'
                    : 'Your bill has been updated.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: colors.textMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;
    if (isAdding) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const BillsScreen()),
      );
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Bill',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        content: Text(
          'Delete "${widget.existingBill!.name}"? This cannot be undone.',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(fontFamily: 'Poppins', color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    color: AppTheme.error,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<BillProvider>().deleteBill(widget.existingBill!.id);
    if (mounted) Navigator.pop(context);
  }

  // ── Date picker ───────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppTheme.primary,
            brightness: Theme.of(ctx).brightness,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final billColor = Color(_colorValue);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Bill' : 'Add Bill',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: colors.textDark,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: colors.textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.error),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            _buildNameField(colors),
            _buildSectionLabel('Category', colors),
            _buildCategoryPicker(colors, billColor),
            _buildAmountField(colors),
            _buildDueDatePicker(colors, billColor),
            _buildRecurringSection(colors, billColor),
            _buildReminderDays(colors, billColor),
            _buildNotesField(colors),
            _buildColorPicker(colors),
          ],
        ),
      ),
      bottomNavigationBar: _buildSaveButton(colors, billColor),
    );
  }

  // ── Form sections ─────────────────────────────────────────────────────────

  Widget _buildSectionLabel(String label, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colors.textMedium,
        ),
      ),
    );
  }

  Widget _buildNameField(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: _nameCtrl,
        textCapitalization: TextCapitalization.words,
        style: TextStyle(fontFamily: 'Poppins', color: colors.textDark, fontSize: 15),
        decoration: InputDecoration(
          labelText: 'Bill Name',
          hintText: 'e.g. Electricity, Netflix',
          filled: true,
          fillColor: colors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: colors.divider),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: colors.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
          ),
        ),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
      ),
    );
  }

  Widget _buildCategoryPicker(AppColors colors, Color billColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: BillCategories.all.map((entry) {
          final isSelected = _category == entry.key;
          return GestureDetector(
            onTap: () => setState(() => _category = entry.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 70,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? billColor.withValues(alpha: 0.15)
                    : colors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? billColor : colors.divider,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    entry.value.icon,
                    color: isSelected ? billColor : colors.textMedium,
                    size: 22,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.value.label,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? billColor : colors.textLight,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAmountField(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: _amountCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
        ],
        style: TextStyle(fontFamily: 'Poppins', color: colors.textDark, fontSize: 15),
        decoration: InputDecoration(
          labelText: 'Amount',
          prefixText: '${CurrencyFormatter.symbol} ',
          prefixStyle: TextStyle(
              fontFamily: 'Poppins',
              color: colors.textMedium,
              fontWeight: FontWeight.w500),
          filled: true,
          fillColor: colors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: colors.divider),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: colors.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
          ),
        ),
        validator: (v) {
          if (v == null || v.isEmpty) return 'Please enter an amount';
          final n = double.tryParse(v);
          if (n == null || n <= 0) return 'Enter a valid amount';
          return null;
        },
      ),
    );
  }

  Widget _buildDueDatePicker(AppColors colors, Color billColor) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final dateStr =
        '${months[_dueDate.month - 1]} ${_dueDate.day}, ${_dueDate.year}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Due Date', colors),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.divider),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_month_rounded,
                      color: billColor, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    dateStr,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      color: colors.textDark,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded,
                      color: colors.textLight, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringSection(AppColors colors, Color billColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Recurring', colors),
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.divider),
            ),
            child: SwitchListTile(
              title: Text(
                'Repeats automatically',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  color: colors.textDark,
                ),
              ),
              subtitle: Text(
                _isRecurring
                    ? 'Bill will repeat ${_recurringType}ly'
                    : 'One-time bill',
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: colors.textLight),
              ),
              value: _isRecurring,
              activeThumbColor: billColor,
              activeTrackColor: billColor.withValues(alpha: 0.4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              onChanged: (v) => setState(() => _isRecurring = v),
            ),
          ),
          if (_isRecurring) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                _recurringChip('Monthly', 'monthly', billColor, colors),
                const SizedBox(width: 8),
                _recurringChip('Weekly', 'weekly', billColor, colors),
                const SizedBox(width: 8),
                _recurringChip('Yearly', 'yearly', billColor, colors),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _recurringChip(
      String label, String value, Color billColor, AppColors colors) {
    final isSelected = _recurringType == value;
    return GestureDetector(
      onTap: () => setState(() => _recurringType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? billColor.withValues(alpha: 0.15) : colors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? billColor : colors.divider,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? billColor : colors.textMedium,
          ),
        ),
      ),
    );
  }

  Widget _buildReminderDays(AppColors colors, Color billColor) {
    const options = [1, 2, 3, 5, 7];
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Remind Me', colors),
          Row(
            children: options.map((days) {
              final isSelected = _reminderDays == days;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _reminderDays = days),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? billColor.withValues(alpha: 0.15)
                          : colors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? billColor : colors.divider,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      days == 1 ? '1 day' : '$days days',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected ? billColor : colors.textMedium,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text(
            'Before due date',
            style: TextStyle(
                fontFamily: 'Poppins', fontSize: 11, color: colors.textLight),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesField(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: _notesCtrl,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        style: TextStyle(fontFamily: 'Poppins', color: colors.textDark, fontSize: 14),
        decoration: InputDecoration(
          labelText: 'Notes (optional)',
          hintText: 'Any extra details...',
          alignLabelWithHint: true,
          filled: true,
          fillColor: colors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: colors.divider),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: colors.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildColorPicker(AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel('Color', colors),
        Wrap(
          spacing: 12,
          children: _colorOptions.map((c) {
            final isSelected = _colorValue == c;
            return GestureDetector(
              onTap: () => setState(() => _colorValue = c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: isSelected
                      ? Border.all(color: Colors.white, width: 3)
                      : null,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Color(c).withValues(alpha: 0.5),
                            blurRadius: 8,
                            spreadRadius: 1,
                          )
                        ]
                      : null,
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 18)
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSaveButton(AppColors colors, Color billColor) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: colors.surface,
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isSaving ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: billColor,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isSaving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2.5))
            : Text(
                _isEditing ? 'Save Changes' : 'Add Bill',
                style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}
