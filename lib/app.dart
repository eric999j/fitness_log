import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'domain.dart';
import 'repository.dart';

class BodyFatApp extends StatelessWidget {
  const BodyFatApp({
    required this.initialProfile,
    required this.initialRecords,
    super.key,
  });

  final Profile? initialProfile;
  final List<Measurement> initialRecords;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fitness Log',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF287D72),
          brightness: Brightness.light,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
        cardTheme: const CardThemeData(margin: EdgeInsets.zero),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6CC3B7),
          brightness: Brightness.dark,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
        cardTheme: const CardThemeData(margin: EdgeInsets.zero),
      ),
      home: BodyFatRoot(
        initialProfile: initialProfile,
        initialRecords: initialRecords,
      ),
    );
  }
}

class BodyFatRoot extends StatefulWidget {
  const BodyFatRoot({
    required this.initialProfile,
    required this.initialRecords,
    super.key,
  });

  final Profile? initialProfile;
  final List<Measurement> initialRecords;

  @override
  State<BodyFatRoot> createState() => _BodyFatRootState();
}

class _BodyFatRootState extends State<BodyFatRoot> {
  late Profile? _profile = widget.initialProfile;
  late List<Measurement> _records = List.of(widget.initialRecords);

  Future<void> _saveProfile(Profile profile) async {
    await AppRepository.saveProfile(profile);
    setState(() => _profile = profile);
  }

  Future<void> _saveMeasurement(Measurement measurement) async {
    final records = List<Measurement>.of(_records)
      ..removeWhere((item) => item.id == measurement.id)
      ..add(measurement)
      ..sort((left, right) {
        final byDate = right.date.compareTo(left.date);
        return byDate == 0 ? right.id.compareTo(left.id) : byDate;
      });
    await AppRepository.saveRecords(records);
    if (mounted) setState(() => _records = records);
  }

  Future<void> _deleteMeasurement(Measurement measurement) async {
    final records = _records
        .where((item) => item.id != measurement.id)
        .toList();
    await AppRepository.saveRecords(records);
    if (mounted) setState(() => _records = records);
  }

  Future<void> _clearAll() async {
    await AppRepository.clear();
    if (mounted) {
      setState(() {
        _profile = null;
        _records = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null) {
      return OnboardingPage(onSave: _saveProfile);
    }
    return HomeShell(
      profile: profile,
      records: _records,
      onSaveProfile: _saveProfile,
      onSaveMeasurement: _saveMeasurement,
      onDeleteMeasurement: _deleteMeasurement,
      onClearAll: _clearAll,
    );
  }
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({required this.onSave, super.key});

  final Future<void> Function(Profile) onSave;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  final _height = TextEditingController(text: '175');
  final _condition = TextEditingController();
  Sex _sex = Sex.male;
  DateTime _birthDate = DateTime(DateTime.now().year - 30);
  MeasurementMethod _method = MeasurementMethod.bia;
  TimePeriod _time = TimePeriod.morning;
  bool _saving = false;

  @override
  void dispose() {
    _height.dispose();
    _condition.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final age = ageOn(_birthDate, DateTime.now());
    if (age < 10 || age > 90) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('初次設定年齡需介於 10–90 歲。')));
      return;
    }
    setState(() => _saving = true);
    await widget.onSave(
      Profile(
        sex: _sex,
        birthDate: _birthDate,
        heightTenths: (double.parse(_height.text) * 10).round(),
        primaryMethod: _method,
        primaryTimePeriod: _time,
        preferredCondition: _condition.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.monitor_heart_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '建立你的量測基準',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '資料只儲存在這台裝置。性別與出生日期只用於套用適當參考，不代表任何診斷。',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    SegmentedButton<Sex>(
                      segments: Sex.values
                          .map(
                            (sex) => ButtonSegment(
                              value: sex,
                              label: Text(sex.label),
                            ),
                          )
                          .toList(),
                      selected: {_sex},
                      onSelectionChanged: (value) =>
                          setState(() => _sex = value.first),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final selected = await showDatePicker(
                          context: context,
                          firstDate: DateTime(DateTime.now().year - 90),
                          lastDate: DateTime.now(),
                          initialDate: _birthDate,
                          helpText: '選擇出生日期',
                        );
                        if (selected != null) {
                          setState(() => _birthDate = selected);
                        }
                      },
                      icon: const Icon(Icons.cake_outlined),
                      label: Text(
                        '出生日期：${formatDate(_birthDate)}'
                        '（${ageOn(_birthDate, DateTime.now())} 歲）',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _height,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: '身高 (cm)',
                        prefixIcon: Icon(Icons.height),
                      ),
                      validator: (value) {
                        final height = double.tryParse(value ?? '');
                        if (height == null || height < 100 || height > 250) {
                          return '請輸入 100–250 cm。';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      '固定量測協議',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<MeasurementMethod>(
                      initialValue: _method,
                      decoration: const InputDecoration(labelText: '主要量測方式'),
                      items: MeasurementMethod.values
                          .map(
                            (method) => DropdownMenuItem(
                              value: method,
                              child: Text(method.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _method = value!),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<TimePeriod>(
                      initialValue: _time,
                      decoration: const InputDecoration(labelText: '主要量測時段'),
                      items: TimePeriod.values
                          .map(
                            (time) => DropdownMenuItem(
                              value: time,
                              child: Text(time.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _time = value!),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _condition,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: '建議量測狀態（選填）',
                        hintText: '例如：固定穿相似服裝、相近活動狀態',
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.arrow_forward),
                      label: const Text('開始使用'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    required this.profile,
    required this.records,
    required this.onSaveProfile,
    required this.onSaveMeasurement,
    required this.onDeleteMeasurement,
    required this.onClearAll,
    super.key,
  });

  final Profile profile;
  final List<Measurement> records;
  final Future<void> Function(Profile) onSaveProfile;
  final Future<void> Function(Measurement) onSaveMeasurement;
  final Future<void> Function(Measurement) onDeleteMeasurement;
  final Future<void> Function() onClearAll;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    const titles = ['量測判讀', '紀錄趨勢', '設定'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_page]),
        actions: [
          if (_page == 1)
            IconButton(
              onPressed: () => setState(() => _page = 0),
              tooltip: '新增量測',
              icon: const Icon(Icons.add),
            ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _page,
          children: [
            InterpretationPage(
              profile: widget.profile,
              records: widget.records,
              onSave: widget.onSaveMeasurement,
            ),
            RecordsPage(
              profile: widget.profile,
              records: widget.records,
              onDelete: _delete,
            ),
            SettingsPage(
              profile: widget.profile,
              onSave: widget.onSaveProfile,
              onClear: widget.onClearAll,
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _page,
        onDestinationSelected: (value) => setState(() => _page = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            selectedIcon: Icon(Icons.monitor_heart),
            label: '判讀',
          ),
          NavigationDestination(
            icon: Icon(Icons.query_stats_outlined),
            selectedIcon: Icon(Icons.query_stats),
            label: '紀錄',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '設定',
          ),
        ],
      ),
    );
  }

  Future<void> _delete(Measurement measurement) async {
    await widget.onDeleteMeasurement(measurement);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${formatDate(measurement.date)} 的量測已刪除'),
        action: SnackBarAction(
          label: '復原',
          onPressed: () => widget.onSaveMeasurement(measurement),
        ),
        duration: const Duration(seconds: 5),
      ),
    );
  }
}

class InterpretationPage extends StatefulWidget {
  const InterpretationPage({
    required this.profile,
    required this.records,
    required this.onSave,
    super.key,
  });

  final Profile profile;
  final List<Measurement> records;
  final Future<void> Function(Measurement) onSave;

  @override
  State<InterpretationPage> createState() => _InterpretationPageState();
}

class _InterpretationPageState extends State<InterpretationPage> {
  final _formKey = GlobalKey<FormState>();
  final _weight = TextEditingController();
  final _bodyFat = TextEditingController();
  final _waist = TextEditingController();
  final _exception = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  late MeasurementMethod _method = widget.profile.primaryMethod;
  late TimePeriod _time = widget.profile.primaryTimePeriod;
  ConditionStatus _condition = ConditionStatus.matches;
  Interpretation? _result;

  @override
  void dispose() {
    _weight.dispose();
    _bodyFat.dispose();
    _waist.dispose();
    _exception.dispose();
    _note.dispose();
    super.dispose();
  }

  void _calculate() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final weight = _weight.text.trim().isEmpty
        ? null
        : double.parse(_weight.text.replaceAll(',', '.'));
    final waist = _waist.text.trim().isEmpty
        ? null
        : double.parse(_waist.text.replaceAll(',', '.'));
    setState(() {
      _result = interpret(
        profile: widget.profile,
        date: _date,
        bodyFat: double.parse(
          _bodyFat.text.replaceAll('%', '').replaceAll(',', '.').trim(),
        ),
        method: _method,
        timePeriod: _time,
        conditionStatus: _condition,
        weight: weight,
        waist: waist,
      );
    });
  }

  Future<void> _save() async {
    _calculate();
    if (_result == null) return;
    final weight = _weight.text.trim().isEmpty
        ? null
        : (double.parse(_weight.text.replaceAll(',', '.')) * 10).round();
    final waist = _waist.text.trim().isEmpty
        ? null
        : (double.parse(_waist.text.replaceAll(',', '.')) * 10).round();
    await widget.onSave(
      Measurement(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: DateTime(_date.year, _date.month, _date.day),
        bodyFatHundredths:
            (double.parse(
                      _bodyFat.text
                          .replaceAll('%', '')
                          .replaceAll(',', '.')
                          .trim(),
                    ) *
                    100)
                .round(),
        weightTenths: weight,
        waistTenths: waist,
        method: _method,
        timePeriod: _time,
        conditionStatus: _condition,
        conditionException: _exception.text.trim(),
        note: _note.text.trim(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('量測已儲存，可在「紀錄」頁查看趨勢。')));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProfileBanner(profile: widget.profile, date: _date),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '本次量測',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final selected = await showDatePicker(
                              context: context,
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now(),
                              initialDate: _date,
                            );
                            if (selected != null) {
                              setState(() => _date = selected);
                            }
                          },
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text('量測日期：${formatDate(_date)}'),
                        ),
                        const SizedBox(height: 12),
                        const Text('體脂率以百分點百分之一保存；輸入 20 或 20% 都可。'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: 240,
                              child: _numberField(
                                _bodyFat,
                                '體脂率 (%)',
                                requiredValue: true,
                                min: 0,
                                max: 60,
                              ),
                            ),
                            SizedBox(
                              width: 240,
                              child: _numberField(
                                _weight,
                                '體重 (kg，選填)',
                                min: 20,
                                max: 300,
                              ),
                            ),
                            SizedBox(
                              width: 240,
                              child: _numberField(
                                _waist,
                                '腰圍 (cm，選填)',
                                min: 30,
                                max: 250,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: 320,
                              child: DropdownButtonFormField<MeasurementMethod>(
                                initialValue: _method,
                                decoration: const InputDecoration(
                                  labelText: '量測方式',
                                ),
                                items: MeasurementMethod.values
                                    .map(
                                      (method) => DropdownMenuItem(
                                        value: method,
                                        child: Text(method.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    setState(() => _method = value!),
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<TimePeriod>(
                                initialValue: _time,
                                decoration: const InputDecoration(
                                  labelText: '量測時段',
                                ),
                                items: TimePeriod.values
                                    .map(
                                      (time) => DropdownMenuItem(
                                        value: time,
                                        child: Text(time.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    setState(() => _time = value!),
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<ConditionStatus>(
                                initialValue: _condition,
                                decoration: const InputDecoration(
                                  labelText: '量測條件',
                                ),
                                items: ConditionStatus.values
                                    .map(
                                      (condition) => DropdownMenuItem(
                                        value: condition,
                                        child: Text(condition.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    setState(() => _condition = value!),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _exception,
                          maxLength: 100,
                          decoration: const InputDecoration(
                            labelText: '條件例外（選填）',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _note,
                          maxLength: 100,
                          decoration: const InputDecoration(labelText: '備註'),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            FilledButton.icon(
                              onPressed: _calculate,
                              icon: const Icon(Icons.analytics_outlined),
                              label: const Text('開始判讀'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _result == null ? null : _save,
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('儲存紀錄'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (_result case final result?) ...[
                  const SizedBox(height: 16),
                  InterpretationResult(result: result, method: _method),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextFormField _numberField(
    TextEditingController controller,
    String label, {
    bool requiredValue = false,
    required double min,
    required double max,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        if ((value == null || value.trim().isEmpty) && !requiredValue) {
          return null;
        }
        final parsed = double.tryParse(
          (value ?? '').replaceAll('%', '').replaceAll(',', '.').trim(),
        );
        if (parsed == null || parsed < min || parsed > max) {
          return '請輸入 $min–$max。';
        }
        return null;
      },
    );
  }
}

class ProfileBanner extends StatelessWidget {
  const ProfileBanner({required this.profile, required this.date, super.key});

  final Profile profile;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 20,
          runSpacing: 10,
          children: [
            _BannerItem(icon: Icons.person_outline, text: profile.sex.label),
            _BannerItem(
              icon: Icons.cake_outlined,
              text: '${ageOn(profile.birthDate, date)} 歲',
            ),
            _BannerItem(
              icon: Icons.height,
              text: '${profile.height.toStringAsFixed(1)} cm',
            ),
            _BannerItem(
              icon: Icons.devices_other_outlined,
              text: profile.primaryMethod.label,
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerItem extends StatelessWidget {
  const _BannerItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 20), const SizedBox(width: 6), Text(text)],
    );
  }
}

class InterpretationResult extends StatelessWidget {
  const InterpretationResult({
    required this.result,
    required this.method,
    super.key,
  });

  final Interpretation result;
  final MeasurementMethod method;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: ListTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('量測品質'),
            subtitle: Text(result.qualityMessage),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            MetricCard(
              title: '成人體脂參考區間',
              value: result.reference,
              note: '僅為族群參考，不代表診斷或整體健康。',
            ),
            MetricCard(title: '脂肪重', value: _format(result.fatMass, 'kg')),
            MetricCard(
              title: '去脂體重',
              value: _format(result.leanMass, 'kg'),
              note: '包含肌肉、水分、骨骼及其他非脂肪組織。',
            ),
            MetricCard(
              title: '腰圍／身高',
              value: result.waistToHeight == null
                  ? '—'
                  : '${result.waistToHeight!.toStringAsFixed(3)}'
                        '（${result.waistToHeightStatus}）',
            ),
            MetricCard(
              title: '腰圍檢核',
              value: result.waistStatus,
              note: '成人性別門檻：女性 80 cm、男性 90 cm。',
            ),
            MetricCard(
              title: '量測誤差',
              value: method.errorHigh == null
                  ? '未設定'
                  : '±${method.errorLow!.toStringAsFixed(0)}'
                        '–${method.errorHigh!.toStringAsFixed(0)} 個百分點',
              note: 'BIA 值為預設經驗範圍，實際誤差可能更大。',
            ),
            MetricCard(title: '考慮最大誤差後', value: result.possibleRange),
            MetricCard(
              title: '低體脂提醒',
              value: result.lowBodyFat ? '低於成人提醒值' : '未顯示提醒',
              note: result.lowBodyFat
                  ? '此為追蹤提醒，不是診斷；若伴隨不適請尋求專業協助。'
                  : '未套用青少年或兒童成人門檻。',
            ),
          ],
        ),
      ],
    );
  }

  static String _format(double? value, String suffix) =>
      value == null ? '—' : '${value.toStringAsFixed(1)} $suffix';
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.title,
    required this.value,
    this.note,
    super.key,
  });

  final String title;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 270,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(note!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class RecordsPage extends StatefulWidget {
  const RecordsPage({
    required this.profile,
    required this.records,
    required this.onDelete,
    super.key,
  });

  final Profile profile;
  final List<Measurement> records;
  final Future<void> Function(Measurement) onDelete;

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  late MeasurementMethod _method = widget.profile.primaryMethod;

  @override
  Widget build(BuildContext context) {
    final summary = summarizeTrend(widget.records, _method);
    final bodyFatPoints = summary.dailyPoints
        .where((point) => point.bodyFat != null)
        .toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<MeasurementMethod>(
          initialValue: _method,
          decoration: const InputDecoration(
            labelText: '體脂趨勢使用的量測方式',
            prefixIcon: Icon(Icons.tune),
          ),
          items: MeasurementMethod.values
              .map(
                (method) =>
                    DropdownMenuItem(value: method, child: Text(method.label)),
              )
              .toList(),
          onChanged: (value) => setState(() => _method = value!),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '28 天教練式回顧',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(summary.message),
                const SizedBox(height: 6),
                Text(
                  '方法：${_method.label}｜近期 ${summary.recentCount} 日'
                  '｜前期 ${summary.previousCount} 日',
                ),
                Text(
                  '條件一致率：${summary.conditionRate == null ? '—' : '${(summary.conditionRate! * 100).round()}%'}',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child: bodyFatPoints.length < 2
                      ? const Center(child: Text('至少兩個日期後會顯示體脂趨勢圖。'))
                      : TrendChart(points: bodyFatPoints),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SummaryMetricCard(title: '體脂率', unit: '%', metric: summary.bodyFat),
            SummaryMetricCard(title: '體重', unit: 'kg', metric: summary.weight),
            SummaryMetricCard(title: '腰圍', unit: 'cm', metric: summary.waist),
          ],
        ),
        const SizedBox(height: 20),
        Text('量測紀錄', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (widget.records.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '目前沒有量測紀錄。請到「判讀」頁輸入第一筆資料。',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...widget.records.map(
            (record) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey(record.id),
                direction: DismissDirection.endToStart,
                background: const _DeleteBackground(),
                onDismissed: (_) => widget.onDelete(record),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        record.bodyFat.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    title: Text(formatDate(record.date)),
                    subtitle: Text(
                      '${record.bodyFat.toStringAsFixed(1)}%｜'
                      '${record.weight == null ? '—' : '${record.weight!.toStringAsFixed(1)} kg'}｜'
                      '${record.waist == null ? '—' : '${record.waist!.toStringAsFixed(1)} cm'}\n'
                      '${record.method.label}・${record.timePeriod.label}・'
                      '條件${record.conditionStatus.label}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      classifyAdultBodyFat(
                        widget.profile.sex,
                        ageOn(widget.profile.birthDate, record.date),
                        record.bodyFat,
                      ),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 32),
        const Text('本 App 僅供一般體組成追蹤與參考，非醫療建議。', textAlign: TextAlign.center),
      ],
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.error,
      child: const Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(right: 24),
          child: Icon(Icons.delete_outline, color: Colors.white),
        ),
      ),
    );
  }
}

class SummaryMetricCard extends StatelessWidget {
  const SummaryMetricCard({
    required this.title,
    required this.unit,
    required this.metric,
    super.key,
  });

  final String title;
  final String unit;
  final WindowMetric metric;

  @override
  Widget build(BuildContext context) {
    String value(double? data) => data == null ? '—' : data.toStringAsFixed(1);
    final change = metric.change;
    return SizedBox(
      width: 270,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('近期 ${value(metric.recent)} $unit'),
              Text('前期 ${value(metric.previous)} $unit'),
              Text(
                change == null
                    ? '變化 資料不足'
                    : '變化 ${change > 0 ? '+' : ''}${change.toStringAsFixed(1)} $unit',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TrendChart extends StatelessWidget {
  const TrendChart({required this.points, super.key});

  final List<DailyPoint> points;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TrendPainter(
        points: points,
        color: Theme.of(context).colorScheme.primary,
        gridColor: Theme.of(context).colorScheme.outlineVariant,
        textColor: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.color,
    required this.gridColor,
    required this.textColor,
  });

  final List<DailyPoint> points;
  final Color color;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((point) => point.bodyFat!).toList();
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final padding = 36.0;
    final range = (maxValue - minValue).clamp(1.0, double.infinity);
    final left = padding;
    final top = 12.0;
    final right = size.width - 12;
    final bottom = size.height - 24;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = top + (bottom - top) * i / 4;
      canvas.drawLine(Offset(left, y), Offset(right, y), gridPaint);
      final value = maxValue - range * i / 4;
      _drawText(canvas, value.toStringAsFixed(1), Offset(2, y - 8));
    }

    final line = Path();
    for (var i = 0; i < points.length; i++) {
      final x =
          left +
          (right - left) * (points.length == 1 ? 0 : i / (points.length - 1));
      final y =
          bottom - ((points[i].bodyFat! - minValue) / range) * (bottom - top);
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = color);
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color,
    );
    _drawText(canvas, formatDate(points.first.date), Offset(left, bottom + 4));
    _drawText(
      canvas,
      formatDate(points.last.date),
      Offset(math.max(left, right - 82), bottom + 4),
    );
  }

  void _drawText(Canvas canvas, String text, Offset position) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: textColor, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      points != oldDelegate.points ||
      color != oldDelegate.color ||
      gridColor != oldDelegate.gridColor;
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.profile,
    required this.onSave,
    required this.onClear,
    super.key,
  });

  final Profile profile;
  final Future<void> Function(Profile) onSave;
  final Future<void> Function() onClear;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _height = TextEditingController();
  final _condition = TextEditingController();
  late Sex _sex = widget.profile.sex;
  late DateTime _birthDate = widget.profile.birthDate;
  late MeasurementMethod _method = widget.profile.primaryMethod;
  late TimePeriod _time = widget.profile.primaryTimePeriod;

  @override
  void initState() {
    super.initState();
    _height.text = widget.profile.height.toStringAsFixed(1);
    _condition.text = widget.profile.preferredCondition;
  }

  @override
  void dispose() {
    _height.dispose();
    _condition.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final height = double.tryParse(_height.text);
    final age = ageOn(_birthDate, DateTime.now());
    if (height == null ||
        height < 100 ||
        height > 250 ||
        age < 10 ||
        age > 90) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('請確認身高 100–250 cm 及年齡 10–90 歲。')),
      );
      return;
    }
    await widget.onSave(
      Profile(
        sex: _sex,
        birthDate: _birthDate,
        heightTenths: (height * 10).round(),
        primaryMethod: _method,
        primaryTimePeriod: _time,
        preferredCondition: _condition.text.trim(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('設定已儲存，衍生結果會立即重新計算。')));
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清除所有資料？'),
        content: const Text('將移除個人設定與所有量測紀錄，此操作無法復原。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('確認清除'),
          ),
        ],
      ),
    );
    if (confirmed == true) await widget.onClear();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '個人資料與量測協議',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                SegmentedButton<Sex>(
                  segments: Sex.values
                      .map(
                        (sex) =>
                            ButtonSegment(value: sex, label: Text(sex.label)),
                      )
                      .toList(),
                  selected: {_sex},
                  onSelectionChanged: (value) =>
                      setState(() => _sex = value.first),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      firstDate: DateTime(DateTime.now().year - 90),
                      lastDate: DateTime.now(),
                      initialDate: _birthDate,
                    );
                    if (selected != null) {
                      setState(() => _birthDate = selected);
                    }
                  },
                  icon: const Icon(Icons.cake_outlined),
                  label: Text(
                    '出生日期：${formatDate(_birthDate)}'
                    '（${ageOn(_birthDate, DateTime.now())} 歲）',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _height,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: '身高 (cm)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MeasurementMethod>(
                  initialValue: _method,
                  decoration: const InputDecoration(labelText: '主要量測方式'),
                  items: MeasurementMethod.values
                      .map(
                        (method) => DropdownMenuItem(
                          value: method,
                          child: Text(method.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _method = value!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<TimePeriod>(
                  initialValue: _time,
                  decoration: const InputDecoration(labelText: '主要量測時段'),
                  items: TimePeriod.values
                      .map(
                        (time) => DropdownMenuItem(
                          value: time,
                          child: Text(time.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _time = value!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _condition,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: '建議量測狀態（選填）'),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('儲存設定'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '參考資料與限制',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 8),
                Text('成人參考：20–79 歲依性別與年齡分組。'),
                Text('10–19 歲及 80–90 歲：可追蹤，但不外推成人分類。'),
                Text('18 歲以上腰圍參考：女性 80 cm、男性 90 cm。'),
                Text('成人低體脂提醒值：女性 15%、男性 10%。'),
                Text('BIA 預設誤差：±3–5 個百分點，實際可能更大。'),
                Text('參考區間不代表診斷、理想身材或整體健康。'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          color: Theme.of(context).colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('資料只存在本機，不提供 CSV 匯入或匯出。'),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _confirmClear,
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('清除所有資料'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Fitness Log 示範 v1.0.0\n\n'
              '本 App 僅供一般體組成追蹤與參考，非醫療建議。'
              '量測方法、裝置、水分與個人狀況都可能影響結果。\n\n'
              '低體脂、腰圍提醒及快速變化不是診斷。若伴隨不適或健康疑慮，請尋求合格專業人員協助。',
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
