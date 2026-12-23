part of 'owner_home_screen.dart';

class _LiveDogScanState extends State<_ScanPreview> {
  OwnerPet? selected;
  String? manualSpecies;
  bool busy = false;
  String? error;

  bool get ar => Localizations.localeOf(context).languageCode == 'ar';

  String tr(String en, String arabic) => ar ? arabic : en;

  @override
  void initState() {
    super.initState();
    selected = widget.initial;
  }

  String? get species => selected?.species ?? manualSpecies;

  bool get canScan => species != null && pc_scan.supportsPet(species!);

  String predictionLabel(String value) {
    if (!ar) return value;

    final key = value.toLowerCase().replaceAll('_', ' ').trim();

    return switch (key) {
      'dermatitis' => 'التهاب الجلد',
      'fungal infection' || 'fungal infections' => 'عدوى فطرية',
      'ringworm' => 'السعفة الجلدية',
      'hypersensitivity' => 'فرط الحساسية',
      'demodicosis' => 'الجرب الديموديكي',
      'flea allergy' => 'حساسية البراغيث',
      'scabies' => 'الجرب',
      'healthy' || 'health' || 'no supported skin condition identified' =>
        'لم يرصد النموذج حالة جلدية من الحالات المدعومة',
      _ => value,
    };
  }

  Future<void> pick(ImageSource source) async {
    if (busy || !canScan) return;

    final pet = selected;
    final animal = species!;

    setState(() {
      busy = true;
      error = null;
    });

    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );

      if (file == null || !mounted) return;

      if (await file.length() > pc_scan.maxPhotoBytes) {
        throw pc_scan.invalidPhoto;
      }

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      final result = await pc_scan.scanPet(bytes, animal);

      if (!mounted) return;

      await showResult(bytes, pet, result);
    } on pc_scan.ScanProblem catch (problem) {
      if (mounted) {
        setState(
          () => error = ar
              ? 'تعذر إكمال الفحص. تحقق من الصورة والاتصال وتسجيل الدخول.'
              : problem.message,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = tr(
            'Could not complete the scan. Try again.',
            'تعذر إكمال الفحص. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> showResult(
    Uint8List bytes,
    OwnerPet? pet,
    pc_scan.ScanResult result,
  ) async {
    final scan = _ScanEntry(DateTime.now(), bytes);
    var saved = false;

    final label = predictionLabel(result.prediction);

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(tr('AI Scan Result', 'نتيجة الفحص الذكي')),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  result.species == 'cat'
                      ? 'PETCARE V6 / CAT'
                      : 'PETCARE V6 / DOG',
                  style: const TextStyle(
                    color: _rust,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                _gap(),
                _scanPhoto5(ctx, bytes),
                _gap(),
                if (pet != null) Text('${pet.name} - ${_day(scan.date)}'),
                _gap(),
                _box(
                  color: _peach,
                  child: _column([
                    Text(
                      tr('AI screening result', 'نتيجة الفحص المبدئي'),
                      style: const TextStyle(
                        color: _hero,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _gap(),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: _rust,
                      ),
                    ),
                    _gap(),
                    Text(
                      tr(
                        'Experimental model prediction',
                        'توقع صادر عن نموذج تجريبي',
                      ),
                    ),
                  ]),
                ),
                _gap(),
                _status5(
                  tr(
                    'Veterinary review recommended',
                    'ينصح بمراجعة الطبيب البيطري',
                  ),
                  tr(
                    'This result is not a diagnosis and cannot confirm that your pet is healthy. A veterinarian should assess any symptoms.',
                    'هذه النتيجة ليست تشخيصا طبيا ولا تؤكد سلامة الحيوان. يجب مراجعة الطبيب البيطري لتقييم الأعراض.',
                  ),
                ),
                _gap(),
                _primary(tr('Find a veterinarian', 'ابحث عن طبيب بيطري'), () {
                  Navigator.pop(ctx);
                  widget.onFindVet();
                }),
                OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(tr('Scan again', 'إعادة الفحص')),
                ),
                if (pet != null)
                  StatefulBuilder(
                    builder: (inner, update) => OutlinedButton(
                      onPressed: saved
                          ? null
                          : () {
                              widget.data.change(
                                () {
                                  final history = widget.data.scans.putIfAbsent(
                                    pet,
                                    () => [],
                                  );

                                  if (!history.contains(scan)) {
                                    history.add(scan);
                                  }
                                },
                                tr(
                                  'Photo saved locally',
                                  'تم حفظ الصورة محليا',
                                ),
                              );

                              update(() => saved = true);
                            },
                      child: Text(
                        saved
                            ? tr('Photo saved', 'تم حفظ الصورة')
                            : tr('Save photo only', 'حفظ الصورة فقط'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pet = selected;

    return _column([
      _Heading(
        tr('AI Skin Scan', 'الفحص الذكي للجلد'),
        tr(
          'Upload a clear skin photo of your dog or cat.',
          'ارفع صورة واضحة لجلد الكلب أو القطة.',
        ),
      ),
      _box(
        color: _peach,
        child: _column([
          Text(
            tr('PetCare AI V6', 'الذكاء الاصطناعي V6'),
            style: const TextStyle(fontWeight: FontWeight.w700, color: _hero),
          ),
          const SizedBox(height: 5),
          Text(
            tr(
              'Experimental screening for dogs and cats. Your photo is sent to the PetCare backend for processing.',
              'فحص تجريبي للكلاب والقطط. يتم إرسال الصورة إلى خادم PetCare لتحليلها.',
            ),
          ),
        ]),
      ),
      _gap(),
      if (widget.pets.isNotEmpty) ...[
        _Section(tr('Select your pet', 'اختر حيوانك')),
        Wrap(
          spacing: 6,
          children: [
            for (final p in widget.pets)
              ChoiceChip(
                label: Text(p.name),
                selected: p == selected,
                onSelected: busy
                    ? null
                    : (v) => setState(() {
                        selected = v ? p : null;
                        manualSpecies = null;
                        error = null;
                      }),
              ),
          ],
        ),
        _gap(),
      ],
      if (pet == null) ...[
        _Section(tr('Animal type', 'نوع الحيوان')),
        Wrap(
          spacing: 8,
          children: [
            for (final animal in ['Dog', 'Cat'])
              ChoiceChip(
                label: Text(
                  animal == 'Dog' ? tr('Dog', 'كلب') : tr('Cat', 'قطة'),
                ),
                selected: manualSpecies == animal,
                onSelected: busy
                    ? null
                    : (v) => setState(() {
                        manualSpecies = v ? animal : null;
                        error = null;
                      }),
              ),
          ],
        ),
      ] else if (!pc_scan.supportsPet(pet.species))
        _status5(
          tr('Unsupported pet', 'حيوان غير مدعوم'),
          tr(
            'Currently supports dogs and cats only.',
            'يدعم الفحص حاليا الكلاب والقطط فقط.',
          ),
        ),
      if (error != null) ...[
        _gap(),
        _status5(tr('Scan stopped', 'توقف الفحص'), error!),
      ],
      if (busy) ...[
        _gap(),
        const LinearProgressIndicator(),
        _gap(),
        Text(tr('Processing photo...', 'جاري تحليل الصورة...')),
      ],
      if (canScan && !busy) ...[
        _gap(),
        _primary(
          tr('Take photo', 'التقاط صورة'),
          () => pick(ImageSource.camera),
        ),
        OutlinedButton.icon(
          onPressed: () => pick(ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(tr('Upload photo', 'رفع صورة')),
        ),
      ],
      if (pet != null && !busy)
        OutlinedButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(
                  title: Text(tr('AI Scan history', 'سجل الفحوصات')),
                ),
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [_scanHistory(widget.data, pet)],
                ),
              ),
            ),
          ),
          child: Text(tr('Scan history', 'سجل الفحوصات')),
        ),
      _gap(),
      Text(
        tr(
          'Use only photos you have permission to process. Avoid identifying details. This tool does not replace veterinary care.',
          'استخدم الصور المسموح لك بتحليلها فقط. تجنب البيانات الشخصية. الفحص لا يغني عن زيارة الطبيب البيطري.',
        ),
        style: const TextStyle(color: _muted, fontSize: 13),
      ),
    ]);
  }
}
