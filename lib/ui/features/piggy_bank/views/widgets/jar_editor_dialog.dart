import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/pig_customization.dart';
import '../../../../../domain/models/piggy_bank_jar.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../../../core/widgets/cozy_dialog_components.dart';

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

/// Cute & cozy modal for creating a new active piggy bank, editing an active
/// or archived piggy bank, or starting a fresh replacement jar after archiving.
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
    _isCustomCategory =
        !matchesPreset && widget.initialCategory.trim().isNotEmpty;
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
    final y = date.year + 543;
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

  bool _isRelativeDaysSelected(int days) {
    if (_targetDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(
      _targetDate!.year,
      _targetDate!.month,
      _targetDate!.day,
    );
    return deadline.difference(today).inDays == days;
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
    final previewSkin = _selectedSkin ?? PigSkin.pink;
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

    return CozyModalShell(
      title: widget.title,
      subtitle: 'ปรับแต่งเป้าหมาย หมวดหมู่ และสีน้องหมูได้ตามใจ',
      headerBadge: _MiniPiggySwatchOrb(skin: previewSkin, size: 46),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (widget.bannerText != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: PocketPigColors.moneyGreenSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: PocketPigColors.moneyGreen.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                widget.bannerText!,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: PocketPigColors.moneyGreenDark,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 1. Jar Name section
          CozyFormSection(
            title: 'ชื่อกระปุก',
            emoji: '🏷️',
            child: CozyTextField(
              fieldKey: const Key('jar_editor_name_input'),
              controller: _nameController,
              maxLength: 28,
              leadingIcon: Icons.savings_rounded,
              hintText: 'เช่น ทริปญี่ปุ่น, กองทุนสำรอง, ฟิกเกอร์ตัวโปรด',
            ),
          ),
          const SizedBox(height: 12),

          // 2. Custom Goal Amount + Quick Presets
          CozyFormSection(
            title: 'เป้าหมายการออม',
            emoji: '🎯',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: PocketPigColors.moneyGreenSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'กำหนดเองได้',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: PocketPigColors.moneyGreenDark,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                CozyTextField(
                  fieldKey: const Key('jar_editor_goal_input'),
                  controller: _goalController,
                  prefixText: '฿',
                  prefixColor: PocketPigColors.moneyGreenDark,
                  accentColor: PocketPigColors.moneyGreen,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  hintText: 'เช่น 3,500',
                  errorText: _goalError,
                  onChanged: (_) => setState(() => _goalError = null),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: JarEditorDialog.goalPresets
                      .map((int preset) {
                        return CozySelectPill(
                          label: formatBaht(preset),
                          selected: liveGoal == preset,
                          selectedGradient: const <Color>[
                            Color(0xFF4CD495),
                            PocketPigColors.moneyGreen,
                          ],
                          onTap: () {
                            _goalController.text = preset.toString();
                            setState(() => _goalError = null);
                          },
                        );
                      })
                      .toList(growable: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Goal Category (Cozy full-pill presets + custom input)
          CozyFormSection(
            title: 'หมวดหมู่เป้าหมาย',
            emoji: '✨',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: 7,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final preset in JarCategoryPreset.presets)
                      CozySelectPill(
                        pillKey: Key('jar_cat_${preset.label}'),
                        emoji: preset.emoji,
                        label: preset.label,
                        selected: !_isCustomCategory &&
                            _selectedCategory == preset.label,
                        onTap: () => setState(() {
                          _isCustomCategory = false;
                          _selectedCategory = preset.label;
                        }),
                      ),
                    CozySelectPill(
                      pillKey: const Key('jar_cat_custom'),
                      emoji: '✏️',
                      label: 'พิมพ์เอง',
                      selected: _isCustomCategory,
                      selectedGradient: const <Color>[
                        Color(0xFF4CD495),
                        PocketPigColors.moneyGreen,
                      ],
                      onTap: () => setState(() => _isCustomCategory = true),
                    ),
                  ],
                ),
                if (_isCustomCategory) ...<Widget>[
                  const SizedBox(height: 10),
                  CozyTextField(
                    fieldKey: const Key('jar_editor_custom_category_input'),
                    controller: _customCategoryController,
                    maxLength: 24,
                    leadingIcon: Icons.edit_rounded,
                    accentColor: PocketPigColors.moneyGreen,
                    hintText: 'พิมพ์หมวดหมู่เอง เช่น คอนเสิร์ต, สัตว์เลี้ยง',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 4. Target Date (Deadline) + Live Daily Savings Calculation
          CozyFormSection(
            title: 'วันกำหนดเส้นตาย',
            emoji: '📅',
            trailing: _targetDate != null
                ? Text(
                    _formatDate(_targetDate!),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: PocketPigColors.pinkDeep,
                    ),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: 7,
                  runSpacing: 8,
                  children: <Widget>[
                    CozySelectPill(
                      pillKey: const Key('jar_deadline_none'),
                      label: 'ไม่กำหนด',
                      selected: _targetDate == null,
                      selectedGradient: const <Color>[
                        Color(0xFFA97490),
                        PocketPigColors.textSecondary,
                      ],
                      onTap: () => setState(() => _targetDate = null),
                    ),
                    CozySelectPill(
                      pillKey: const Key('jar_deadline_7d'),
                      label: '+7 วัน',
                      selected: _isRelativeDaysSelected(7),
                      onTap: () => _setRelativeDays(7),
                    ),
                    CozySelectPill(
                      pillKey: const Key('jar_deadline_30d'),
                      label: '+30 วัน',
                      selected: _isRelativeDaysSelected(30),
                      onTap: () => _setRelativeDays(30),
                    ),
                    CozySelectPill(
                      pillKey: const Key('jar_deadline_90d'),
                      label: '+90 วัน',
                      selected: _isRelativeDaysSelected(90),
                      onTap: () => _setRelativeDays(90),
                    ),
                    CozySelectPill(
                      pillKey: const Key('jar_deadline_pick'),
                      icon: Icons.calendar_today_rounded,
                      label: _targetDate != null
                          ? _formatDate(_targetDate!)
                          : 'เลือกวันที่',
                      selected: _targetDate != null &&
                          !_isRelativeDaysSelected(7) &&
                          !_isRelativeDaysSelected(30) &&
                          !_isRelativeDaysSelected(90),
                      onTap: _pickCustomDate,
                    ),
                  ],
                ),
                if (previewDays != null && previewPerDay != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    key: const Key('jar_editor_daily_preview'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[Color(0xFFECFCF3), Color(0xFFE0F9EC)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: PocketPigColors.moneyGreen.withValues(
                          alpha: 0.32,
                        ),
                      ),
                    ),
                    child: Text(
                      previewPerDay == 0
                          ? '🎉 ยอดถึงเป้าหมายแล้วก่อนเส้นตาย ${_formatDate(_targetDate!)}'
                          : '✨ เหลือ $previewDays วัน • ต้องออมวันละ ${formatBaht(previewPerDay)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.moneyGreenDark,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 5. Free Pastel Piggy Swatches (Live 3D snout orbs!)
          if (widget.showSkinPicker) ...<Widget>[
            const SizedBox(height: 12),
            CozyFormSection(
              title: 'สีน้องหมูพาสเทล',
              emoji: '🎨',
              trailing: const Text(
                'ฟรี ไม่ใช้แต้ม',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: PocketPigColors.textMuted,
                ),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: PigSkin.freePastelSkins
                    .map((PigSkin skin) {
                      final selected = _selectedSkin == skin;
                      return GestureDetector(
                        key: Key('jar_editor_${skin.id}'),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedSkin = skin);
                        },
                        child: AnimatedScale(
                          scale: selected ? 1.12 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          curve: Curves.easeOutBack,
                          child: _MiniPiggySwatchOrb(
                            skin: skin,
                            size: 38,
                            selected: selected,
                          ),
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
            ),
          ],
        ],
      ),
      actions: Row(
        children: <Widget>[
          Expanded(
            flex: 2,
            child: CozySecondaryButton(
              label: 'ยกเลิก',
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: CozyPrimaryButton(
              buttonKey: const Key('jar_editor_submit_button'),
              label: widget.submitLabel,
              onTap: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPiggySwatchOrb extends StatelessWidget {
  const _MiniPiggySwatchOrb({
    required this.skin,
    required this.size,
    this.selected = false,
  });

  final PigSkin skin;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.32, -0.35),
          colors: <Color>[skin.swatchLight, skin.swatchMid, skin.swatchDark],
        ),
        border: Border.all(
          color: selected ? PocketPigColors.pinkDeep : Colors.white,
          width: selected ? 2.6 : 2.0,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: (selected ? PocketPigColors.pinkPrimary : skin.swatchDark)
                .withValues(alpha: selected ? 0.42 : 0.25),
            blurRadius: selected ? 10 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: size * 0.46,
          height: size * 0.32,
          decoration: BoxDecoration(
            color: skin.swatchLight.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              _dot(skin.swatchDark, size),
              SizedBox(width: size * 0.08),
              _dot(skin.swatchDark, size),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(Color color, double parentSize) {
    return Container(
      width: (parentSize * 0.075).clamp(2.4, 4.0),
      height: (parentSize * 0.13).clamp(4.0, 6.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
