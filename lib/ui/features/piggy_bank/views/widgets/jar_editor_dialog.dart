import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/pig_customization.dart';
import '../../../../../domain/models/piggy_bank_jar.dart';
import '../../../../core/theme/pocket_pig_theme.dart';

/// Result payload returned by [JarEditorDialog] when creating, editing, or
/// archiving-and-starting a piggy bank jar.
@immutable
class JarEditorResult {
  const JarEditorResult({
    required this.name,
    required this.goalAmount,
    required this.category,
    required this.targetDate,
    required this.clearTargetDate,
    this.skin,
  });

  final String name;
  final int goalAmount;
  final String category;
  final DateTime? targetDate;
  final bool clearTargetDate;
  final PigSkin? skin;
}

/// Reusable dialog for creating a new active piggy bank, editing an existing
/// active or archived piggy bank, or configuring a replacement jar after
/// archiving. Supports custom goal amounts, preset + custom categories,
/// target deadline with daily savings preview, and free pastel skin picker.
class JarEditorDialog extends StatefulWidget {
  const JarEditorDialog({
    super.key,
    required this.title,
    required this.submitLabel,
    required this.initialName,
    required this.initialGoal,
    required this.initialCategory,
    this.initialTargetDate,
    this.initialSkin,
    this.currentBalanceForPreview = 0,
    this.showSkinPicker = true,
    this.bannerText,
  });

  final String title;
  final String submitLabel;
  final String initialName;
  final int initialGoal;
  final String initialCategory;
  final DateTime? initialTargetDate;
  final PigSkin? initialSkin;
  final int currentBalanceForPreview;
  final bool showSkinPicker;
  final String? bannerText;

  static const List<int> goalPresets = <int>[1000, 5000, 10000, 50000, 100000];

  static Future<JarEditorResult?> show(
    BuildContext context, {
    required String title,
    required String submitLabel,
    required String initialName,
    required int initialGoal,
    required String initialCategory,
    DateTime? initialTargetDate,
    PigSkin? initialSkin,
    int currentBalanceForPreview = 0,
    bool showSkinPicker = true,
    String? bannerText,
  }) {
    return showDialog<JarEditorResult>(
      context: context,
      builder: (BuildContext _) => JarEditorDialog(
        title: title,
        submitLabel: submitLabel,
        initialName: initialName,
        initialGoal: initialGoal,
        initialCategory: initialCategory,
        initialTargetDate: initialTargetDate,
        initialSkin: initialSkin,
        currentBalanceForPreview: currentBalanceForPreview,
        showSkinPicker: showSkinPicker,
        bannerText: bannerText,
      ),
    );
  }

  @override
  State<JarEditorDialog> createState() => _JarEditorDialogState();
}

class _JarEditorDialogState extends State<JarEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _goalController;
  late final TextEditingController _customCategoryController;

  late String _selectedCategory;
  late bool _isCustomCategory;
  DateTime? _targetDate;
  PigSkin? _selectedSkin;
  String? _goalError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _goalController = TextEditingController(text: widget.initialGoal.toString());

    final matchesPreset = JarCategoryPreset.presets.any(
      (JarCategoryPreset p) => p.label == widget.initialCategory,
    );
    _isCustomCategory = !matchesPreset && widget.initialCategory.trim().isNotEmpty;
    _selectedCategory = matchesPreset
        ? widget.initialCategory
        : JarCategoryPreset.presets.first.label;
    _customCategoryController = TextEditingController(
      text: _isCustomCategory ? widget.initialCategory : '',
    );
    _targetDate = widget.initialTargetDate;
    _selectedSkin = widget.initialSkin;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _goalController.dispose();
    _customCategoryController.dispose();
    super.dispose();
  }

  int _parseGoal() {
    final cleaned = _goalController.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(cleaned) ?? 0;
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year + 543; // Buddhist Era year familiar in Thai UX
    return '$d/$m/$y';
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final initial = _targetDate != null && _targetDate!.isAfter(now)
        ? _targetDate!
        : now.add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  void _setRelativeDays(int days) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() => _targetDate = today.add(Duration(days: days)));
  }

  void _submit() {
    final goal = _parseGoal();
    if (goal <= 0) {
      setState(() => _goalError = 'กรุณาใส่เป้าหมายมากกว่า ฿0');
      return;
    }

    final resolvedCategory = _isCustomCategory
        ? (_customCategoryController.text.trim().isEmpty
              ? 'ออมทั่วไป'
              : _customCategoryController.text.trim())
        : _selectedCategory;

    Navigator.of(context).pop(
      JarEditorResult(
        name: _nameController.text.trim().isEmpty
            ? widget.initialName
            : _nameController.text.trim(),
        goalAmount: goal,
        category: resolvedCategory,
        targetDate: _targetDate,
        clearTargetDate: _targetDate == null,
        skin: _selectedSkin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liveGoal = _parseGoal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int? previewDays;
    int? previewPerDay;
    if (_targetDate != null && liveGoal > 0) {
      final deadline = DateTime(
        _targetDate!.year,
        _targetDate!.month,
        _targetDate!.day,
      );
      final diff = deadline.difference(today).inDays;
      previewDays = diff <= 0 ? 1 : diff;
      final remaining = liveGoal > widget.currentBalanceForPreview
          ? liveGoal - widget.currentBalanceForPreview
          : 0;
      previewPerDay = remaining == 0 ? 0 : (remaining / previewDays).ceil();
    }

    return AlertDialog(
      title: Text(
        widget.title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: PocketPigColors.textPrimary,
        ),
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (widget.bannerText != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: PocketPigColors.moneyGreenSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    widget.bannerText!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: PocketPigColors.moneyGreenDark,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 1. Jar Name
              const Text(
                'ชื่อกระปุก',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: PocketPigColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const Key('jar_editor_name_input'),
                controller: _nameController,
                maxLength: 28,
                decoration: InputDecoration(
                  hintText: 'เช่น ทริปญี่ปุ่น, กองทุนสำรอง, ฟิกเกอร์ตัวโปรด',
                  filled: true,
                  fillColor: PocketPigColors.surfaceTint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: PocketPigColors.borderSoftPink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 2. Custom Goal Amount + Quick Presets
              const Text(
                'เป้าหมายการออม (กำหนดเองได้)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: PocketPigColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const Key('jar_editor_goal_input'),
                controller: _goalController,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                onChanged: (_) => setState(() => _goalError = null),
                decoration: InputDecoration(
                  prefixText: '฿ ',
                  prefixStyle: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: PocketPigColors.moneyGreenDark,
                  ),
                  hintText: 'เช่น 3500',
                  errorText: _goalError,
                  filled: true,
                  fillColor: PocketPigColors.surfaceTint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: PocketPigColors.borderSoftPink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: JarEditorDialog.goalPresets
                    .map((int preset) {
                      final isSelected = liveGoal == preset;
                      return ChoiceChip(
                        label: Text(formatBaht(preset)),
                        selected: isSelected,
                        onSelected: (_) {
                          _goalController.text = preset.toString();
                          setState(() => _goalError = null);
                        },
                        selectedColor: PocketPigColors.pinkPrimary,
                        backgroundColor: PocketPigColors.surfaceTint,
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : PocketPigColors.textPrimary,
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),

              // 3. Goal Category (Presets + Custom)
              const Text(
                'หมวดหมู่เป้าหมาย (Category)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: PocketPigColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final preset in JarCategoryPreset.presets)
                    ChoiceChip(
                      key: Key('jar_cat_${preset.label}'),
                      label: Text('${preset.emoji} ${preset.label}'),
                      selected: !_isCustomCategory &&
                          _selectedCategory == preset.label,
                      onSelected: (_) => setState(() {
                        _isCustomCategory = false;
                        _selectedCategory = preset.label;
                      }),
                      selectedColor: PocketPigColors.pinkPrimary,
                      backgroundColor: PocketPigColors.surfaceTint,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: (!_isCustomCategory &&
                                _selectedCategory == preset.label)
                            ? Colors.white
                            : PocketPigColors.textPrimary,
                      ),
                    ),
                  ChoiceChip(
                    key: const Key('jar_cat_custom'),
                    label: const Text('✏️ พิมพ์เอง'),
                    selected: _isCustomCategory,
                    onSelected: (_) => setState(() => _isCustomCategory = true),
                    selectedColor: PocketPigColors.moneyGreen,
                    backgroundColor: PocketPigColors.surfaceTint,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _isCustomCategory
                          ? Colors.white
                          : PocketPigColors.textPrimary,
                    ),
                  ),
                ],
              ),
              if (_isCustomCategory) ...<Widget>[
                const SizedBox(height: 8),
                TextField(
                  key: const Key('jar_editor_custom_category_input'),
                  controller: _customCategoryController,
                  maxLength: 24,
                  decoration: InputDecoration(
                    hintText: 'พิมพ์หมวดหมู่เอง เช่น คอนเสิร์ต, สัตว์เลี้ยง',
                    filled: true,
                    fillColor: PocketPigColors.surfaceTint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: PocketPigColors.borderSoftPink,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // 4. Target Date (Deadline) + Live Daily Savings Calculation
              const Text(
                'วันกำหนดเส้นตาย (Target Date)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: PocketPigColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  ChoiceChip(
                    key: const Key('jar_deadline_none'),
                    label: const Text('ไม่กำหนด'),
                    selected: _targetDate == null,
                    onSelected: (_) => setState(() => _targetDate = null),
                    selectedColor: PocketPigColors.textSecondary,
                    backgroundColor: PocketPigColors.surfaceTint,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _targetDate == null
                          ? Colors.white
                          : PocketPigColors.textPrimary,
                    ),
                  ),
                  ActionChip(
                    key: const Key('jar_deadline_7d'),
                    label: const Text('+7 วัน'),
                    backgroundColor: PocketPigColors.surfaceTint,
                    onPressed: () => _setRelativeDays(7),
                  ),
                  ActionChip(
                    key: const Key('jar_deadline_30d'),
                    label: const Text('+30 วัน'),
                    backgroundColor: PocketPigColors.surfaceTint,
                    onPressed: () => _setRelativeDays(30),
                  ),
                  ActionChip(
                    key: const Key('jar_deadline_90d'),
                    label: const Text('+90 วัน'),
                    backgroundColor: PocketPigColors.surfaceTint,
                    onPressed: () => _setRelativeDays(90),
                  ),
                  ActionChip(
                    key: const Key('jar_deadline_pick'),
                    avatar: const Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: PocketPigColors.pinkDeep,
                    ),
                    label: Text(
                      _targetDate != null
                          ? _formatDate(_targetDate!)
                          : 'เลือกวันที่',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: PocketPigColors.pinkDeep,
                      ),
                    ),
                    backgroundColor: PocketPigColors.surfaceTint,
                    onPressed: _pickCustomDate,
                  ),
                ],
              ),
              if (previewDays != null && previewPerDay != null) ...<Widget>[
                const SizedBox(height: 8),
                Container(
                  key: const Key('jar_editor_daily_preview'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: PocketPigColors.moneyGreenSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    previewPerDay == 0
                        ? '🎉 ยอดถึงเป้าหมายแล้วก่อนเส้นตาย ${_formatDate(_targetDate!)}'
                        : '📅 เส้นตาย ${_formatDate(_targetDate!)} (เหลือ $previewDays วัน) • ต้องออมวันละ ${formatBaht(previewPerDay)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: PocketPigColors.moneyGreenDark,
                    ),
                  ),
                ),
              ],

              // 5. Optional Free Pastel Color Picker for the Jar
              if (widget.showSkinPicker) ...<Widget>[
                const SizedBox(height: 14),
                const Text(
                  'สีน้องหมูพาสเทล (ฟรี ไม่ใช้แต้ม)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PigSkin.freePastelSkins
                      .map((PigSkin skin) {
                        final selected = _selectedSkin == skin;
                        return GestureDetector(
                          key: Key('jar_editor_${skin.id}'),
                          onTap: () => setState(() => _selectedSkin = skin),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: const Alignment(-0.3, -0.35),
                                colors: <Color>[
                                  skin.swatchLight,
                                  skin.swatchMid,
                                  skin.swatchDark,
                                ],
                              ),
                              border: Border.all(
                                color: selected
                                    ? PocketPigColors.pinkDeep
                                    : Colors.white,
                                width: selected ? 2.6 : 1.8,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: skin.swatchDark.withValues(alpha: 0.28),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: selected
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          key: const Key('jar_editor_submit_button'),
          style: FilledButton.styleFrom(
            backgroundColor: PocketPigColors.pinkPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          onPressed: _submit,
          child: Text(
            widget.submitLabel,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
