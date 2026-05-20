import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/goal_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../services/storage_service.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/loading_widget.dart';

class AddGoalScreen extends StatefulWidget {
  final GoalModel? existingGoal;

  const AddGoalScreen({super.key, this.existingGoal});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  final _savedController = TextEditingController();
  final _storageService = StorageService();

  File? _goalImage;
  DateTime _deadline = DateTime.now().add(const Duration(days: 30));
  bool _isLoading = false;

  bool get _isEditing => widget.existingGoal != null;

  bool get _canShowPreview {
    final target = double.tryParse(_targetController.text) ?? 0;
    final saved = double.tryParse(_savedController.text) ?? 0;
    return target > 0 && saved >= 0;
  }

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _titleController.text = widget.existingGoal!.title;
      _targetController.text = widget.existingGoal!.targetAmount.toStringAsFixed(2);
      _savedController.text = widget.existingGoal!.savedAmount.toStringAsFixed(2);
      _deadline = widget.existingGoal!.deadline;
    }
    _targetController.addListener(_onAmountChanged);
    _savedController.addListener(_onAmountChanged);
  }

  void _onAmountChanged() => setState(() {});

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _savedController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      setState(() => _goalImage = File(picked.path));
    }
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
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
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final uid = context.read<AuthProvider>().user!.uid;
      final goalProvider = context.read<GoalProvider>();
      final goalId = _isEditing ? widget.existingGoal!.id : const Uuid().v4();

      String goalImageUrl = _isEditing ? widget.existingGoal!.goalImage : '';
      if (_goalImage != null) {
        final oldPath = _isEditing && widget.existingGoal!.goalImage.isNotEmpty
            ? widget.existingGoal!.goalImage
            : null;
        goalImageUrl = await _storageService.uploadGoalImage(
          uid: uid,
          goalId: goalId,
          imageFile: _goalImage!,
          oldImagePath: oldPath,
        );
      }

      final goal = GoalModel(
        id: goalId,
        uid: uid,
        title: _titleController.text.trim(),
        targetAmount: double.parse(_targetController.text.replaceAll(',', '')),
        savedAmount: double.parse(_savedController.text.replaceAll(',', '')),
        goalImage: goalImageUrl,
        deadline: _deadline,
        createdAt: _isEditing ? widget.existingGoal!.createdAt : DateTime.now(),
      );

      bool success = false;
      if (_isEditing) {
        success = await goalProvider.updateGoal(goal);
      } else {
        success = await goalProvider.addGoal(goal);
      }

      if (!mounted) return;

      if (success) {
        await showSuccessDialog(
          context,
          message: _isEditing ? 'Goal Updated! ✏️' : 'Goal Created! 🎯',
          subMessage: _isEditing
              ? 'Your goal has been updated.'
              : 'Start saving towards your goal!',
        );
        if (mounted) Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Failed to save goal. Try again.'),
          backgroundColor: AppTheme.error,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppTheme.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: colors.textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEditing ? 'Edit Goal' : 'New Goal',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700,
              fontSize: 18, color: colors.textDark),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            20, 8, 20,
            MediaQuery.of(context).viewInsets.bottom + 40,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImagePicker(colors),
                const SizedBox(height: 20),

                CustomTextField(
                  label: 'Goal Title',
                  controller: _titleController,
                  prefixIcon: Icons.flag_rounded,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Goal title is required';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                CustomTextField(
                  label: 'Target Amount (₱)',
                  controller: _targetController,
                  prefixIcon: Icons.track_changes_rounded,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Target amount required';
                    final amount = double.tryParse(v);
                    if (amount == null || amount <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                CustomTextField(
                  label: 'Already Saved (₱)',
                  controller: _savedController,
                  prefixIcon: Icons.savings_rounded,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter 0 if none';
                    final saved = double.tryParse(v);
                    if (saved == null || saved < 0) return 'Enter a valid amount';
                    final target = double.tryParse(_targetController.text) ?? 0;
                    if (saved > target) return 'Saved cannot exceed target';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                _buildDeadlinePicker(colors),
                const SizedBox(height: 14),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _canShowPreview ? _buildProgressPreview(colors) : const SizedBox.shrink(),
                ),

                if (_canShowPreview) const SizedBox(height: 14),

                CustomButton(
                  label: _isEditing ? 'Update Goal' : 'Create Goal 🎯',
                  onPressed: _submit,
                  isLoading: _isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker(AppColors colors) {
    final hasLocalImage = _goalImage != null;
    final existingPath = widget.existingGoal?.goalImage ?? '';
    final hasExistingImage = existingPath.isNotEmpty;
    final hasAnyImage = hasLocalImage || hasExistingImage;

    ImageProvider? bgImage;
    if (hasLocalImage) {
      bgImage = FileImage(_goalImage!);
    } else if (hasExistingImage) {
      bgImage = StorageService.isLocalPath(existingPath)
          ? FileImage(File(existingPath)) as ImageProvider
          : NetworkImage(existingPath);
    }

    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: double.infinity,
        height: 150,
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2), width: 1.5),
          image: bgImage != null
              ? DecorationImage(image: bgImage, fit: BoxFit.cover)
              : null,
        ),
        child: hasAnyImage
            ? Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                  ),
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.add_photo_alternate_rounded,
                        color: AppTheme.primary, size: 26),
                  ),
                  const SizedBox(height: 8),
                  const Text('Add Goal Image (optional)',
                      style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                          color: AppTheme.primary, fontWeight: FontWeight.w500)),
                ],
              ),
      ),
    );
  }

  Widget _buildDeadlinePicker(AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Deadline',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                fontWeight: FontWeight.w500, color: colors.textMedium)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickDeadline,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.divider, width: 1.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded, color: AppTheme.primary, size: 20),
                const SizedBox(width: 12),
                Text(
                  '${_deadline.day}/${_deadline.month}/${_deadline.year}',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                      fontWeight: FontWeight.w500, color: colors.textDark),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: colors.textLight),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressPreview(AppColors colors) {
    final target = double.tryParse(_targetController.text) ?? 0;
    final saved = double.tryParse(_savedController.text) ?? 0;
    final progress = target > 0 ? (saved / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      key: const ValueKey('progress_preview'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Progress Preview',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                      fontWeight: FontWeight.w600, color: AppTheme.primary)),
              Text('${(progress * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 13,
                      fontWeight: FontWeight.w700, color: AppTheme.primary)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
              minHeight: 10,
            ),
          ),
        ],
      ),
    );
  }
}
