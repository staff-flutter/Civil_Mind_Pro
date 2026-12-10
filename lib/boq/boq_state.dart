import 'package:flutter/foundation.dart';
import 'boq_calculator.dart';
import 'boq_catalog.dart';
import 'boq_models.dart';
import 'boq_storage.dart';

/// Drives both the BOQ Generator wizard and the list of saved BOQs
/// the Viewer reads from. One instance should be created above
/// `HomeShell` (or wherever BoqGeneratorScreen/BoqViewerScreen live)
/// and passed down, the same way `AppState` is used elsewhere.
class BoqState extends ChangeNotifier {
  final BoqStorageService _storage = BoqStorageService();

  bool booted = false;
  List<ProjectRef> projects = [];
  List<BoqDraft> savedDrafts = [];

  // ---- wizard state ----
  int step = 0; // 0 categories, 1 dimensions, 2 review, 3 saved
  ProjectRef? selectedProject;
  String boqVersion = 'v1 — New';
  final Set<String> selectedCategoryIds = {};
  final Map<String, Map<String, dynamic>> dimensionValues = {};
  BoqDraft? lastSavedDraft;

  Future<void> boot() async {
    projects = await _storage.loadProjects();
    savedDrafts = await _storage.loadDrafts();
    if (projects.isNotEmpty) selectedProject = projects.first;
    _seedDefaultDimensions();
    booted = true;
    notifyListeners();
  }
  /// Re-reads saved BOQs from storage (used by pull-to-refresh).
  Future<void> reloadDrafts() async {
    savedDrafts = await _storage.loadDrafts();
    notifyListeners();
  }
  void _seedDefaultDimensions() {
    for (final cat in BoqCatalog.categories) {
      dimensionValues.putIfAbsent(cat.id, () {
        final map = <String, dynamic>{};
        for (final field in cat.fields) {
          map[field.key] = field.defaultValue;
        }
        return map;
      });
    }
  }

  // ---- step 0: category selection ----
  void toggleCategory(String id) {
    if (selectedCategoryIds.contains(id)) {
      selectedCategoryIds.remove(id);
    } else {
      selectedCategoryIds.add(id);
    }
    notifyListeners();
  }

  void selectAllP1() {
    selectedCategoryIds
      ..clear()
      ..addAll(BoqCatalog.categories.where((c) => c.priority == BoqPriority.p1).map((c) => c.id));
    notifyListeners();
  }

  void clearSelection() {
    selectedCategoryIds.clear();
    notifyListeners();
  }

  void setProject(ProjectRef project) {
    selectedProject = project;
    notifyListeners();
  }

  void setVersion(String version) {
    boqVersion = version;
    notifyListeners();
  }

  // ---- step 1: dimensions ----
  void setDimensionValue(String categoryId, String key, dynamic value) {
    dimensionValues.putIfAbsent(categoryId, () => {});
    dimensionValues[categoryId]![key] = value;
    notifyListeners();
  }

  /// Ordered list of selected categories, in catalog order (not
  /// selection order) so the UI is stable regardless of click order.
  List<BoqCategoryDef> get orderedSelectedCategories =>
      BoqCatalog.categories.where((c) => selectedCategoryIds.contains(c.id)).toList();

  BoqCategoryResult resultFor(String categoryId) {
    return BoqCalculator.calculate(categoryId, dimensionValues[categoryId] ?? {});
  }

  List<BoqCategoryResult> get liveResults =>
      orderedSelectedCategories.map((c) => resultFor(c.id)).toList();

  double get liveGrandTotal => liveResults.fold(0.0, (sum, r) => sum + r.subtotal);

  // ---- navigation ----
  void goToStep(int s) {
    step = s;
    notifyListeners();
  }

  void nextStep() {
    if (step < 3) step++;
    notifyListeners();
  }

  void previousStep() {
    if (step > 0) step--;
    notifyListeners();
  }

  void resetWizard() {
    step = 0;
    selectedCategoryIds.clear();
    dimensionValues.clear();
    _seedDefaultDimensions();
    boqVersion = 'v1 — New';
    notifyListeners();
  }

  // ---- save ----
  Future<BoqDraft> saveAsDraft() async {
    final project = selectedProject ?? projects.first;
    final draft = BoqDraft(
      id: 'boq${DateTime.now().millisecondsSinceEpoch}',
      project: project,
      version: 'v1 — Draft',
      selectedCategoryIds: selectedCategoryIds.toList(),
      dimensionValues: Map.of(dimensionValues.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v)))),
      results: liveResults,
      status: BoqStatus.draft,
      generatedDate: DateTime.now(),
    );
    savedDrafts = [draft, ...savedDrafts];
    lastSavedDraft = draft;
    await _storage.saveDrafts(savedDrafts);
    step = 3;
    notifyListeners();
    return draft;
  }
  /// Saves a draft built outside the wizard (e.g. by the Cost Calculator).
  /// Same id => replaces the existing draft instead of duplicating it.
  Future<BoqDraft> upsertDraft(BoqDraft draft) async {
    savedDrafts = [draft, ...savedDrafts.where((d) => d.id != draft.id)];
    lastSavedDraft = draft;
    await _storage.saveDrafts(savedDrafts);
    notifyListeners();
    return draft;
  }
  Future<void> setDraftStatus(String draftId, BoqStatus status) async {
    final draft = savedDrafts.firstWhere((d) => d.id == draftId);
    draft.status = status;
    await _storage.saveDrafts(savedDrafts);
    notifyListeners();
  }
}
