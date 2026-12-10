import 'dart:convert';
import 'dart:io';

import 'package:civil_mind_pro/services/api_services.dart';
import 'package:civil_mind_pro/services/labour_service.dart';
import 'package:civil_mind_pro/services/material_category_services.dart';
import 'package:civil_mind_pro/services/project_services.dart';
import 'package:civil_mind_pro/user_role.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/material_category.dart';
import 'package:civil_mind_pro/widgets/project_record.dart';
import 'package:flutter/foundation.dart';

import 'models/labour_models.dart';
import 'models/material_item.dart';
import 'models/organization.dart';
import 'storage_service.dart';
import 'services/organization_service.dart';

import 'services/material_item_service.dart';
import 'models/project_classification_model.dart';
import 'services/project_classification_service.dart';
import 'models/evidence_record.dart';
import 'services/evidence_service.dart';
import 'models/lifecycle_gate_model.dart';
import 'services/lifecycle_service.dart';
import 'models/inspection_lot_model.dart';
import 'services/inspection_service.dart';
import 'models/project_control.dart';
import 'services/control_service.dart';
import 'models/legal_source_model.dart';
import 'services/legal_source_service.dart';
import 'models/statutory_form_model.dart';
import 'services/statutory_form_service.dart';
import 'models/defect_logger_model.dart';
import 'services/defect_service.dart';
import 'models/rate_master_model.dart';
import 'services/rate_master_service.dart';
import 'models/formula_category_model.dart';
import 'services/formula_category_service.dart';
import 'package:dio/dio.dart';
/// Single source of truth for users, SOP checklists, and who is
/// currently logged in. Widgets rebuild via ChangeNotifier / AnimatedBuilder.
class AppState extends ChangeNotifier {
  final StorageService _storage = StorageService();
  final AuthService _authService = AuthService();
  final OrganizationService _organizationService = OrganizationService();
  final ProjectService _projectService = ProjectService();
  final MaterialCategoryService _materialCategoryService = MaterialCategoryService();
  final MaterialItemService _materialItemService = MaterialItemService();
  final ProjectClassificationService _classificationService = ProjectClassificationService();
  final EvidenceService _evidenceService = EvidenceService();
  final LifecycleService _lifecycleService = LifecycleService();
  final InspectionService _inspectionService = InspectionService();
  final ControlService _controlService = ControlService();
  final LegalSourceService _legalSourceService = LegalSourceService();
  final StatutoryFormService _statutoryFormService = StatutoryFormService();
  final DefectService _defectService = DefectService();
  final RateMasterService _rateMasterService = RateMasterService();
  final FormulaCategoryService _formulaCategoryService = FormulaCategoryService();
  late final LabourService _labourService = LabourService(/* same Dio as MaterialItemService */);
  String? currentUserRole;
  String? currentUserReg;
  // IMPORTANT: while this is true, boot() sets currentUser to a fake
  // local dev user (see _devUser() below) that has no real
  // organizationId — so login() being wired to the real API won't
  // matter until you either set this to false, or actually go through
  // your login screen. Leaving this on will keep reproducing the same
  // "No organization found" error regardless of the login fix.
  static const bool devAutoLogin = false;
  bool booted = false;
  List<AppUser> users = [];
  List<AppUser> usersDropdown = [];
  List<SopCategory> sopCategories = [];
  AppUser? currentUser;

  // --- live users-page state --------------------------------------------
  bool isLoadingUsers = false;
  String? usersError;

  // --- organization state -------------------------------------------
  List<Organization> organizations = [];
  Organization? currentOrganization;
  bool isLoadingOrganizations = false;
  String? organizationsError;

  // --- project state ---------------------------------------------------
  List<ProjectRecord> apiProjects = [];
  ProjectRecord? currentProjectRecord;
  List<ProjectDropdownItem> projectsDropdown = [];
  bool isLoadingProjects = false;
  String? projectsError;

  // --- material category state ------------------------------------------
  List<MaterialCategory> materialCategories = [];
  List<MaterialCategory> inactiveMaterialCategories = [];
  List<MaterialCategory> materialCategoriesDropdown = [];
  bool isLoadingMaterialCategories = false;
  String? materialCategoriesError;

  // --- material item state ------------------------------------------------
  List<MaterialItem> materialItems = [];
  List<MaterialItem> inactiveMaterialItems = [];
  List<MaterialItem> materialItemsDropdown = [];
  bool isLoadingMaterialItems = false;
  String? materialItemsError;

  // --- project classification state ---
  ProjectClassification? classification;          // null = not created yet for this project
  List<ProjectAppointment> appointments = [];
  bool isLoadingClassification = false;
  String? classificationError;

  // --- evidence state ---
  List<EvidenceRecord> evidence = [];
  bool isLoadingEvidence = false;
  String? evidenceError;

  // --- lifecycle gates state ---
  List<LifecycleGate> gates = [];
  bool isLoadingGates = false;
  String? gatesError;

// --- inspection lots state ---
  List<InspectionLot> lots = [];
  bool isLoadingLots = false;
  String? lotsError;

  // --- controls state (paginated, 78A) ---
  List<ProjectControl> controls = [];
  bool isLoadingControls = false;
  bool isLoadingMoreControls = false;
  String? controlsError;
  int controlsPage = 1;
  int controlsLimit = 20;
  int? controlsTotal;
  bool controlsHasMore = false;
  String? controlsTypeFilter;   // STOP / CHANGE / NCR / RFI, null = all
  String? controlsSearch;

  // --- legal sources state ---
  List<LegalSource> legalSources = [];
  bool isLoadingLegalSources = false;
  String? legalSourcesError;

  // --- statutory forms state ---
  List<StatutoryFormRecord> statutoryForms = [];
  bool isLoadingForms = false;
  String? formsError;

  // --- defects state ---
  List<DefectRecord> defects = [];
  List<DefectRecord> deletedDefects = [];
  bool isLoadingDefects = false;
  String? defectsError;

  // --- rate master state ---
  List<RateMasterCategory> rmCategories = [];
  List<RateMasterCategory> rmInactiveCategories = [];
  List<RateMasterItem> rmItems = [];
  List<RateMasterItem> rmInactiveItems = [];
  bool isLoadingRm = false;
  String? rmError;

  // --- formula categories state ---
  List<FormulaCategoryRecord> fcCategories = [];
  List<FormulaCategoryRecord> fcInactive = [];
  bool isLoadingFc = false;
  String? fcError;

  // --- labour ledger state --
  List<LabourCategory> labourCategories = [];
  List<LabourItem> labourItems = [];
  bool isLoadingLabour = false;
  String? labourError;

  Future<String?> createLabourCategory(String name) async {
    final err = _requireOrgId();
    if (err != null) return err;
    try {
      // 'categoryName' matches your material categories; change if the labour API differs.
      await _labourService.createCategory(currentUser!.organizationId!, {'categoryName': name.trim()});
      await fetchLabourCategories();
      return null;
    } catch (e) {
      return _labourMsg(e);
    }
  }

  Future<void> boot() async {
    // Must happen before any request is made — sets up the persistent
    // cookie jar (see api_client.dart).
    await ApiClient.instance.ensureInitialized();

    users = await _storage.loadUsers();
    sopCategories = await _storage.loadSop();

    // 5. Try to restore a previous session (valid cookie surviving a
    // restart) before falling back to the local dev user. If this
    // succeeds, currentUser is populated with a real organizationId.
    final restored = await checkIsAuthenticated();

    if (!restored && devAutoLogin && currentUser == null) {
      currentUser = _devUser();
    }
    await fetchUsersDropdown();
    debugPrint('usersDropdown count: ${usersDropdown.length}');
    for (final u in usersDropdown) {
      debugPrint('dropdown user: ${u.id} | ${u.name} | ${u.email} | ${u.role}');
    }
    booted = true;
    notifyListeners();
  }

  bool get isLoggedIn => currentUser != null;

  int logoVersion = 0;

  /// 5. GET /api/auth/v1/isauthenticated
  /// Cheap session check — use on app start (instead of/alongside
  /// devAutoLogin) to see if a previous session cookie is still valid
  /// before showing the login screen.
  Future<bool> checkIsAuthenticated() async {
    try {
      final res = await _authService.isAuthenticated();
      debugPrint('isauthenticated response: $res');
      final data = res['data'] as Map<String, dynamic>?;
      if (data == null) return false;

      var user = _userFromApi(data);
      var source = data;

      if (user.organizationId == null || user.organizationId!.isEmpty) {
        try {
          final me = await _authService.me();
          final meData = me['data'] as Map<String, dynamic>?;
          if (meData != null) {
            user = _userFromApi(meData);
            source = meData;
          }
        } catch (e) {
          debugPrint('/me fallback failed: $e');
        }
      }

      currentUser = user;
      _captureIdentity(source);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      debugPrint('auth check: ${e.message}');
      return false;
    } catch (e) {
      return false;
    }
  }
  String _labourMsg(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['message'] != null) return d['message'].toString();
      return e.message ?? 'Network error';
    }
    return 'Something went wrong.';
  }

  Future<void> fetchLabourCategories() async {
    final err = _requireOrgId();
    if (err != null) { labourError = err; notifyListeners(); return; }
    try {
      final res = await _labourService.getCategories(currentUser!.organizationId!);
      labourCategories = LabourService.listOf(res, const ['categories'])
          .map(LabourCategory.fromJson).toList();
      labourError = null;
    } catch (e) {
      labourError = _labourMsg(e);
    }
    notifyListeners();
  }

  Future<void> fetchLabourItems() async {
    debugPrint('ORG ID in use: ${currentUser?.organizationId}');
    final err = _requireOrgId();
    if (err != null) { labourError = err; notifyListeners(); return; }
    isLoadingLabour = true;
    notifyListeners();
    try {
      final res = await _labourService.getItems(currentUser!.organizationId!);
      print('labour items raw: $res'); // remove once field names are confirmed
      print('ORG ID in use: ${currentUser?.organizationId}');
      labourItems = LabourService.listOf(res, const ['items', 'labourItems'])
          .map(LabourItem.fromJson).where((i) => i.isActive).toList();
      print('parsed labour items: ${labourItems.length}');
      labourError = null;
    } catch (e) {
      labourError = _labourMsg(e);
    }
    isLoadingLabour = false;
    notifyListeners();
  }

  Future<String?> createLabourItem({
    required String categoryId,
    required String name,
    required String skillLevel,
    required double dailyRate,
    required double halfDayRate,
    required double otPerHour,
    String? notes,
  }) async {
    final err = _requireOrgId();
    if (err != null) return err;
    try {
      await _labourService.createItem(
        currentUser!.organizationId!,
        LabourItem.buildBody(categoryId: categoryId, name: name, skillLevel: skillLevel,
            dailyRate: dailyRate, halfDayRate: halfDayRate, otPerHour: otPerHour, notes: notes),
      );
      await fetchLabourItems();
      return null;
    } catch (e) {
      return _labourMsg(e);
    }
  }

  Future<String?> updateLabourItem(String id, {
    required String categoryId,
    required String name,
    required String skillLevel,
    required double dailyRate,
    required double halfDayRate,
    required double otPerHour,
    String? notes,
  }) async {
    final err = _requireOrgId();
    if (err != null) return err;
    try {
      await _labourService.updateItem(
        currentUser!.organizationId!, id,
        LabourItem.buildBody(categoryId: categoryId, name: name, skillLevel: skillLevel,
            dailyRate: dailyRate, halfDayRate: halfDayRate, otPerHour: otPerHour, notes: notes),
      );
      await fetchLabourItems();
      return null;
    } catch (e) {
      return _labourMsg(e);
    }
  }

  Future<String?> softDeleteLabourItem(String id) async {
    final err = _requireOrgId();
    if (err != null) return err;
    try {
      await _labourService.deleteItem(currentUser!.organizationId!, id);
      labourItems.removeWhere((i) => i.id == id);
      notifyListeners();
      return null;
    } catch (e) {
      return _labourMsg(e);
    }
  }

  /// Pulls the live user list for the org from the backend
  /// (GET /api/auth/v1/) and replaces the in-memory + cached list.
  /// Falls back to whatever's already loaded (local cache) on failure
  /// so the Users page doesn't go blank if the request fails.
  Future<void> fetchUsers() async {
    isLoadingUsers = true;
    usersError = null;
    notifyListeners();

    try {
      final res = await _authService.fetchUsers();
      final list = _listFrom(res['data'], const ['users', 'docs', 'items', 'data']);
      users = list.map(_userFromApi).toList();
      await _storage.saveUsers(users);
    } on ApiException catch (e) {
      usersError = e.message;
      debugPrint('fetchUsers failed: ${e.statusCode} ${e.message}');
    } catch (e) {
      debugPrint('fetchUsers error: $e');
      usersError = 'Could not load users. Check your connection and try again.';
    } finally {
      isLoadingUsers = false;
      notifyListeners();
    }
  }
  /// 9A. GET /api/auth/v1/drop-down?isActive=
  Future<void> fetchUsersDropdown({bool? isActive = true}) async {
    try {
      final res = await _authService.fetchUsersDropdown(isActive: isActive);
      debugPrint('usersDropdown raw: $res');
      final data = res['data'];
      debugPrint('usersDropdown data type: ${data.runtimeType}');
      final list = _listFrom(data, const ['users', 'dropdown', 'result', 'docs', 'items', 'data']);
      usersDropdown = list.map(_userFromApi).toList();
      notifyListeners();
    } on ApiException catch (e) {
      debugPrint('fetchUsersDropdown failed: ${e.statusCode} ${e.message}');
    } catch (e) {
      debugPrint('fetchUsersDropdown error: $e');
    }
  }
  // Maps a raw API user object onto the existing AppUser model.
  // TODO: confirm these field names against a real response from
  // GET /api/auth/v1/ — 'id' vs '_id', 'active' vs 'isActive', etc.
  // are best guesses since the endpoint doc doesn't spell out the
  // user object shape.
  // Handles both {data: {user: {...}}} and flat {data: {...}} shapes
  Map<String, dynamic> _unwrapUser(Map<String, dynamic> data) {
    final inner = data['user'];
    return inner is Map<String, dynamic> ? inner : data;
  }

  // Maps a raw API user object onto the existing AppUser model.
  AppUser _userFromApi(Map<String, dynamic> raw) {
    final json = _unwrapUser(raw);
    final user = AppUser(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? json['userName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: _roleFromApi(json['role']?.toString()),
      password: '',
      lastLogin: (json['lastLogin'] ?? json['last_login'] ?? '—').toString(),
      organizationId: _idOf(json['organizationId'] ?? json['organization_id']),
    );
    user.active = json['active'] ?? json['isActive'] ?? true;
    return user;
  }

  String? _idOf(dynamic v) {
    if (v == null) return null;
    if (v is Map) return (v['_id'] ?? v['id'])?.toString();
    return v.toString();
  }


  // Your real roles are owner/admin/cto/staff; UserRole currently only
  // has admin/manager/designer/billing/client. Unrecognized roles fall
  // back to `client` so nothing crashes — update once the enum is
  // migrated to match the backend.
  UserRole _roleFromApi(String? raw) {
    switch (raw) {
      case 'admin':
        return UserRole.admin;
    // TODO: 'owner', 'cto', 'staff' — no matching UserRole yet.
      default:
        return UserRole.client;
    }
  }

  /// NOW ASYNC — this is a breaking change to the method signature.
  /// Whatever login screen calls this needs to `await` it and handle
  /// Future<String?> instead of a plain String?.
  ///
  /// Calls the real login endpoint. On success, currentUser is
  /// populated from the backend's response — including organizationId,
  /// which addUser() needs to register teammates.
  Future<String?> login(String email, String password) async {
    try {
      final res = await _authService.login(email: email.trim(), password: password);
      final data = res['data'] as Map<String, dynamic>?;
      if (data == null) return 'Unexpected response from server.';

      final user = _userFromApi(data);
      currentUser = user;
      _captureIdentity(data);

      // Keep the local users list in sync so the Users page shows this
      // account too, without waiting for a separate fetchUsers() call.
      final idx = users.indexWhere((u) => u.id == user.id || u.email.toLowerCase() == user.email.toLowerCase());
      if (idx == -1) {
        users.add(user);
      } else {
        users[idx] = user;
      }
      await _storage.saveUsers(users);

      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not log in. Check your connection and try again.';
    }
  }
// --- Project classification & appointments (57-63) ---------------------

  List<Map<String, dynamic>> _listFrom(dynamic data, List<String> keys) {
    dynamic raw = data;
    if (data is Map) {
      raw = null;
      for (final k in keys) {
        if (data[k] != null) { raw = data[k]; break; }
      }
    }
    return raw is List ? raw.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
  }
  Map<String, dynamic>? _obj(dynamic data, List<String> keys) {
    if (data is! Map) return null;
    for (final k in keys) {
      if (data[k] is Map) return Map<String, dynamic>.from(data[k] as Map);
    }
    return Map<String, dynamic>.from(data);
  }
  /// Loads classification + appointments for one project.
  Future<void> loadClassificationFor(String projectId) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      classificationError = orgError;
      notifyListeners();
      return;
    }
    final orgId = currentUser!.organizationId!;

    isLoadingClassification = true;
    classificationError = null;
    classification = null;
    appointments = [];
    notifyListeners();

    // 58 — a 404 (or empty data) just means it hasn't been created yet.
    try {
      final res = await _classificationService.fetchClassification(orgId, projectId);
      debugPrint('classification GET raw: $res'); // remove once confirmed
      final data = res['data'];
      final obj = data is Map
          ? Map<String, dynamic>.from((data['classification'] is Map ? data['classification'] : data) as Map)
          : null;
// Only a real record (has an _id) counts as "exists".
      final hasId = obj != null && (obj['_id'] ?? obj['id']) != null;
      classification = hasId ? ProjectClassification.fromJson(obj) : null;
    } on ApiException catch (e) {
      if (e.statusCode != 404) classificationError = e.message;
    } catch (e) {
      debugPrint('fetchClassification error: $e');
      classificationError = 'Could not load the classification.';
    }

    // 61
    try {
      final res = await _classificationService.fetchAppointments(orgId, projectId);
      appointments = _listFrom(res['data'], ['appointments', 'docs', 'items'])
          .map(ProjectAppointment.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode != 404) classificationError ??= e.message;
    } catch (e) {
      debugPrint('fetchAppointments error: $e');
      classificationError ??= 'Could not load appointments.';
    }

    isLoadingClassification = false;
    notifyListeners();
  }

  /// Creates (57) if none exists yet, otherwise updates (59). Null = success.
  Future<String?> saveClassification(String projectId, Map<String, dynamic> body) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    final orgId = currentUser!.organizationId!;

    try {
      Map<String, dynamic> res;
      if (classification?.id == null) {
        res = await _classificationService.createClassification(orgId, projectId, body);
      } else {
        try {
          res = await _classificationService.updateClassification(orgId, projectId, body);
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
          // Server has no record after all: create it instead.
          res = await _classificationService.createClassification(orgId, projectId, body);
        }
      }
      debugPrint('classification save raw: $res'); // remove once confirmed

      final data = res['data'];
      final obj = data is Map
          ? Map<String, dynamic>.from((data['classification'] is Map ? data['classification'] : data) as Map)
          : null;
      if (obj != null && (obj['_id'] ?? obj['id']) != null) {
        classification = ProjectClassification.fromJson(obj);
        notifyListeners();
      } else {
        await loadClassificationFor(projectId); // fall back to re-reading the real record
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('saveClassification error: $e');
      return 'Could not save the classification.';
    }
  }

  /// 60. Null = success.
  Future<String?> createAppointment(String projectId, Map<String, dynamic> body) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _classificationService.createAppointment(currentUser!.organizationId!, projectId, body);
      await loadClassificationFor(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not create the appointment.';
    }
  }

  /// 63. Null = success.
  Future<String?> verifyAppointment(String projectId, String appointmentId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _classificationService.verifyAppointment(
          currentUser!.organizationId!, projectId, appointmentId);
      await loadClassificationFor(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not verify the appointment.';
    }
  }

  // --- Evidence (64-66) ---------------------------------------------------

  /// 65. Loads all evidence for one project.
  Future<void> loadEvidenceFor(String projectId, {bool silent = false}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      evidenceError = orgError;
      notifyListeners();
      return;
    }

    if (!silent) {
      isLoadingEvidence = true;
      evidenceError = null;
      evidence = [];
      notifyListeners();
    }

    try {
      final res = await _evidenceService.fetchEvidence(currentUser!.organizationId!, projectId);
      evidence = _listFrom(res['data'], ['evidences', 'evidence', 'docs', 'items'])
          .map(EvidenceRecord.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode != 404) evidenceError = e.message;
    } catch (e) {
      debugPrint('loadEvidenceFor error: $e');
      evidenceError = 'Could not load evidence.';
    } finally {
      isLoadingEvidence = false;
      notifyListeners();
    }
  }

  /// 64. Uploads a file as evidence, then reloads the list. Null = success.
  Future<String?> uploadEvidence({
    required String projectId,
    required String filePath,
    required String fileName,
    String contextKind = 'general',
    String? contextRefId,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _evidenceService.uploadEvidence(
        currentUser!.organizationId!,
        projectId,
        filePath: filePath,
        fileName: fileName,
        contextKind: contextKind,
        contextRefId: contextRefId,
      );
      await loadEvidenceFor(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('uploadEvidence error: $e');
      return 'Could not upload the evidence. Check your connection and try again.';
    }
  }

  /// 66. Single record (not needed by the list screen; handy for deep links).
  Future<EvidenceRecord?> fetchEvidenceRecord(String projectId, String evidenceId) async {
    if (_requireOrgId() != null) return null;
    try {
      final res = await _evidenceService.fetchEvidenceById(currentUser!.organizationId!, projectId, evidenceId);
      final data = res['data'];
      return data is Map<String, dynamic> ? EvidenceRecord.fromJson(data) : null;
    } catch (_) {
      return null;
    }
  }

  // --- Lifecycle gates (67-71) ---------------------------------------------

  void _replaceGate(LifecycleGate updated) {
    final i = gates.indexWhere((g) => g.id == updated.id);
    if (i != -1) gates[i] = updated;
  }

  LifecycleGate? _gateFromData(dynamic data) {
    if (data is! Map<String, dynamic>) return null;
    final obj = data['gate'] is Map<String, dynamic> ? data['gate'] as Map<String, dynamic> : data;
    return obj['_id'] == null && obj['id'] == null ? null : LifecycleGate.fromJson(obj);
  }

  /// 68
  Future<void> loadGates(String projectId) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      gatesError = orgError;
      notifyListeners();
      return;
    }
    isLoadingGates = true;
    gatesError = null;
    gates = [];
    notifyListeners();
    try {
      final res = await _lifecycleService.fetchGates(currentUser!.organizationId!, projectId);
      gates = _listFrom(res['data'], ['gates', 'lifeCycles', 'lifecycle', 'docs', 'items'])
          .map(LifecycleGate.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode != 404) gatesError = e.message;
    } catch (e) {
      debugPrint('loadGates error: $e');
      gatesError = 'Could not load lifecycle gates.';
    } finally {
      isLoadingGates = false;
      notifyListeners();
    }
  }

  /// 67. Null = success.
  Future<String?> initGates(String projectId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _lifecycleService.init(currentUser!.organizationId!, projectId);
      await loadGates(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not initialize the gates.';
    }
  }
  Future<T> _withGateKey<T>(LifecycleGate gate, Future<T> Function(String key) call) async {
    try {
      return await call(gate.gateId);
    } on ApiException catch (e) {
      final notFound = e.statusCode == 404 || e.message.toLowerCase().contains('not found');
      if (!notFound || gate.id.isEmpty || gate.id == gate.gateId) rethrow;
      return await call(gate.id);
    }
  }
  /// 70. Saves the gate's local edits. Null = success.
  Future<String?> saveGateDraft(String projectId, LifecycleGate gate) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      final res = await _withGateKey(gate, (key) => _lifecycleService.updateGate(
          currentUser!.organizationId!, projectId, key, gate.toDraftJson()));
      final updated = _gateFromData(res['data']);
      if (updated != null) _replaceGate(updated);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('saveGateDraft error: $e');
      return 'Could not save the gate.';
    }
  }


  /// 71. Saves the draft first, then locks. Null = success.
  Future<String?> lockGate(String projectId, LifecycleGate gate, Map<String, dynamic> body) async {
    final saveErr = await saveGateDraft(projectId, gate);
    if (saveErr != null) return saveErr;
    try {
      final lockBody = {...body}; // role + registrationNumber come from the selected appointment
      debugPrint('lock body: $lockBody');
      final res = await _withGateKey(gate, (key) => _lifecycleService.lockGate(
          currentUser!.organizationId!, projectId, key, lockBody));
      final updated = _gateFromData(res['data']);
      if (updated != null) {
        _replaceGate(updated);
      } else {
        await loadGates(projectId);
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('lockGate error: $e');
      return 'Could not lock the gate.';
    }
  }
// --- Inspection lots (72-76) ---------------------------------------------

  InspectionLot? _lotFromData(dynamic data) {
    if (data is! Map<String, dynamic>) return null;
    final obj = data['lot'] is Map<String, dynamic>
        ? data['lot'] as Map<String, dynamic>
        : (data['inspectionLot'] is Map<String, dynamic> ? data['inspectionLot'] as Map<String, dynamic> : data);
    return obj['_id'] == null && obj['id'] == null ? null : InspectionLot.fromJson(obj);
  }

  void _replaceLot(InspectionLot updated) {
    final i = lots.indexWhere((l) => l.id == updated.id);
    if (i != -1) lots[i] = updated;
  }

  /// 73
  Future<void> loadLots(String projectId, {String? gateId}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      lotsError = orgError;
      notifyListeners();
      return;
    }
    isLoadingLots = true;
    lotsError = null;
    lots = [];
    notifyListeners();
    try {
      final res = await _inspectionService.fetchLots(currentUser!.organizationId!, projectId, gateId: gateId);
      debugPrint('lots raw: $res');
      lots = _listFrom(res['data'], ['lots', 'inspectionLots', 'docs', 'items'])
          .map(InspectionLot.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode != 404) lotsError = e.message;
    } catch (e) {
      debugPrint('loadLots error: $e');
      lotsError = 'Could not load inspection lots.';
    } finally {
      isLoadingLots = false;
      notifyListeners();
    }
  }

  /// 72. Null = success.
  Future<String?> createLot(String projectId, Map<String, dynamic> body, {String? reloadGateId}) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _inspectionService.createLot(currentUser!.organizationId!, projectId, body);
      await loadLots(projectId, gateId: reloadGateId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('createLot error: $e');
      return 'Could not create the inspection lot.';
    }
  }

  /// 75. Null = success.
  Future<String?> updateLot(String projectId, InspectionLot lot) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      final res = await _inspectionService.updateLot(
          currentUser!.organizationId!, projectId, lot.id, lot.toDraftJson());
      final updated = _lotFromData(res['data']);
      if (updated != null) _replaceLot(updated);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('updateLot error: $e');
      return 'Could not update the inspection lot.';
    }
  }

  /// 76. Null = success.
  Future<String?> releaseLot(String projectId, InspectionLot lot,
      {String? notes, String? role, String? registrationNumber}) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      debugPrint('release body role=$role reg=$registrationNumber');
      final res = await _inspectionService.releaseLot(
          currentUser!.organizationId!, projectId, lot.id, {
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (role != null) 'role': role,
        if (registrationNumber != null) 'registrationNumber': registrationNumber,
      });
      final updated = _lotFromData(res['data']);
      if (updated != null) {
        _replaceLot(updated);
      } else {
        await loadLots(projectId);
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('releaseLot error: $e');
      return 'Could not release the inspection lot.';
    }
  }

  /// Uploads evidence (64) with lot context, then links it into the lot (75).
  Future<String?> attachEvidenceToLot({
    required String projectId,
    required InspectionLot lot,
    required String filePath,
    required String fileName,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      final res = await _evidenceService.uploadEvidence(
        currentUser!.organizationId!,
        projectId,
        filePath: filePath,
        fileName: fileName,
        contextKind: 'lot',
        contextRefId: lot.id,
      );
      final data = res['data'];
      final obj = data is Map<String, dynamic>
          ? (data['evidence'] is Map<String, dynamic> ? data['evidence'] as Map<String, dynamic> : data)
          : null;
      final newId = (obj?['_id'] ?? obj?['id'])?.toString();
      if (newId != null) {
        lot.evidenceIds = [...lot.evidenceIds, newId];
        final err = await updateLot(projectId, lot);
        if (err != null) return err;
      }
      await loadEvidenceFor(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('attachEvidenceToLot error: $e');
      return 'Could not attach the evidence.';
    }
  }
  /// Uploads a file as gate evidence (64) and links it into the gate's evidenceIds (70).
  Future<String?> attachEvidenceToGate({
    required String projectId,
    required LifecycleGate gate,
    required String filePath,
    required String fileName,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      final res = await _withGateKey(gate, (key) => _evidenceService.uploadEvidence(
        currentUser!.organizationId!,
        projectId,
        filePath: filePath,
        fileName: fileName,
        contextKind: 'gate',
        contextRefId: key,
      ));
      final data = res['data'];
      final obj = data is Map<String, dynamic>
          ? (data['evidence'] is Map<String, dynamic> ? data['evidence'] as Map<String, dynamic> : data)
          : null;
      final newId = (obj?['_id'] ?? obj?['id'])?.toString();
      if (newId != null) {
        gate.evidenceIds = [...gate.evidenceIds, newId];
        final err = await saveGateDraft(projectId, gate);
        if (err != null) return err;
      }
      await loadEvidenceFor(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('attachEvidenceToGate error: $e');
      return 'Could not attach the evidence.';
    }
  }
// --- Controls (77-80) -----------------------------------------------------

  int? _asInt(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

  /// 78A. Loads page 1 using the current filters (or appends the next page).
  /// Kept under the old name so existing callers (raise/close/select project) still work.
  Future<void> loadControls(String projectId, {bool silent = false, bool append = false}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      controlsError = orgError;
      notifyListeners();
      return;
    }
    final page = append ? controlsPage + 1 : 1;
    if (append) {
      if (isLoadingMoreControls) return;
      isLoadingMoreControls = true;
      notifyListeners();
    } else if (!silent) {
      isLoadingControls = true;
      controlsError = null;
      controls = [];
      notifyListeners();
    }
    try {
      final res = await _controlService.fetchControlsPaged(
        currentUser!.organizationId!, projectId,
        type: controlsTypeFilter, search: controlsSearch,
        page: page, limit: controlsLimit,
      );
      debugPrint('controls v2 raw: $res'); // remove once the pagination shape is confirmed
      final data = res['data'];
      final items = _listFrom(data, ['controls', 'docs', 'items', 'results'])
          .map(ProjectControl.fromJson).toList();

      final metaRaw = (data is Map ? (data['pagination'] ?? data['meta']) : null) ?? res['pagination'] ?? data;
      final meta = metaRaw is Map ? metaRaw : const {};
      final total = _asInt(meta['total'] ?? meta['totalDocs'] ?? meta['totalCount']);
      final totalPages = _asInt(meta['totalPages'] ?? meta['pages']);

      controls = append ? [...controls, ...items] : items;
      controlsPage = page;
      controlsTotal = total;
      controlsHasMore = totalPages != null
          ? page < totalPages
          : (total != null ? controls.length < total : items.length >= controlsLimit);
      controlsError = null;
    } on ApiException catch (e) {
      if (e.statusCode != 404) controlsError = e.message;
    } catch (e) {
      debugPrint('loadControls error: $e');
      controlsError = 'Could not load controls.';
    } finally {
      isLoadingControls = false;
      isLoadingMoreControls = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreControls(String projectId) {
    if (!controlsHasMore) return Future.value();
    return loadControls(projectId, append: true);
  }

  /// Changes the filters and reloads from page 1.
  Future<void> setControlFilters(String projectId, {String? type, String? search}) {
    controlsTypeFilter = type;
    controlsSearch = search;
    return loadControls(projectId);
  }

  void resetControlFilters() {
    controlsTypeFilter = null;
    controlsSearch = null;
    controlsPage = 1;
    controlsHasMore = false;
    controlsTotal = null;
  }

  /// 77. Null = success.
  Future<String?> raiseControl(String projectId, Map<String, dynamic> body) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _controlService.raise(currentUser!.organizationId!, projectId, body);
      await loadControls(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('raiseControl error: $e');
      return 'Could not raise the control.';
    }
  }

  /// 80. Uploads any chosen files as evidence in ONE bulk call (66A), then closes
  /// the control with the resolution and evidence IDs. Null = success.
  Future<String?> closeControl({
    required String projectId,
    required ProjectControl control,
    required String resolution,
    required String role,
    required String registrationNumber,
    List<({String path, String name})> files = const [],
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    final orgId = currentUser!.organizationId!;
    try {
      final ids = <String>[...control.evidenceIds];
      if (files.isNotEmpty) {
        final res = await _evidenceService.uploadEvidenceBulk(
          orgId, projectId,
          files: files,
          contextKind: 'control',
          contextRefId: control.id,
        );
        ids.addAll(_evidenceIdsFrom(res['data']));
      }
      await _controlService.close(orgId, projectId, control.id, {
        'resolution': resolution.trim(),
        'evidenceIds': ids,
        'role': role,
        'registrationNumber': registrationNumber,
      });
      await loadControls(projectId);
      await loadEvidenceFor(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('closeControl error: $e');
      return 'Could not close the control.';
    }
  }
  // --- Legal sources (81-85) ------------------------------------------------

  /// 82
  Future<void> loadLegalSources(String projectId, {bool silent = false}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      legalSourcesError = orgError;
      notifyListeners();
      return;
    }
    if (!silent) {
      isLoadingLegalSources = true;
      legalSourcesError = null;
      legalSources = [];
      notifyListeners();
    }
    try {
      final res = await _legalSourceService.fetchSources(currentUser!.organizationId!, projectId);
      legalSources = _listFrom(res['data'], ['legalSources', 'sources', 'docs', 'items'])
          .map(LegalSource.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode != 404) legalSourcesError = e.message;
    } catch (e) {
      debugPrint('loadLegalSources error: $e');
      legalSourcesError = 'Could not load legal sources.';
    } finally {
      isLoadingLegalSources = false;
      notifyListeners();
    }
  }

  /// 81. Null = success.
  Future<String?> createLegalSource(String projectId, Map<String, dynamic> body) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _legalSourceService.createSource(currentUser!.organizationId!, projectId, body);
      await loadLegalSources(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('createLegalSource error: $e');
      return 'Could not create the legal source.';
    }
  }

  /// 84. Null = success. Editing a verified source may reset it to UNVERIFIED
  /// server-side, so the list is reloaded to reflect the real status.
  Future<String?> updateLegalSource(String projectId, String sourceId, Map<String, dynamic> body) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _legalSourceService.updateSource(currentUser!.organizationId!, projectId, sourceId, body);
      await loadLegalSources(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('updateLegalSource error: $e');
      return 'Could not update the legal source.';
    }
  }

  /// 85. Null = success.
  Future<String?> verifyLegalSource(String projectId, String sourceId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _legalSourceService.verifySource(currentUser!.organizationId!, projectId, sourceId);
      await loadLegalSources(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('verifyLegalSource error: $e');
      return 'Could not verify the legal source.';
    }
  }
  // --- Statutory forms (86-90) ----------------------------------------------

  /// 87
  Future<void> loadForms(String projectId, {String? gateId, bool silent = false}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      formsError = orgError;
      notifyListeners();
      return;
    }
    if (!silent) {
      isLoadingForms = true;
      formsError = null;
      statutoryForms = [];
      notifyListeners();
    }
    try {
      final res = await _statutoryFormService.fetchForms(currentUser!.organizationId!, projectId, gateId: gateId);
      statutoryForms = _listFrom(res['data'], ['forms', 'statutoryForms', 'docs', 'items'])
          .map(StatutoryFormRecord.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode != 404) formsError = e.message;
    } catch (e) {
      debugPrint('loadForms error: $e');
      formsError = 'Could not load statutory forms.';
    } finally {
      isLoadingForms = false;
      notifyListeners();
    }
  }

  /// 86. Null = success.
  Future<String?> initForms(String projectId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _statutoryFormService.init(currentUser!.organizationId!, projectId);
      await loadForms(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not initialize the statutory forms.';
    }
  }

  /// 89. Null = success.
  Future<String?> saveFormDraft(String projectId, StatutoryFormRecord form) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _withFormKey(form, (key) => _statutoryFormService.updateForm(
          currentUser!.organizationId!, projectId, key, form.toDraftJson()));
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('saveFormDraft error: $e');
      return 'Could not save the form.';
    }
  }

  /// 90. Saves the draft first, then signs. Reloads the list. Null = success.
  Future<String?> signForm(String projectId, StatutoryFormRecord form, {String? gateFilter}) async {
    final saveErr = await saveFormDraft(projectId, form);
    if (saveErr != null) return saveErr;
    try {
      await _withFormKey(form, (key) => _statutoryFormService.signForm(
          currentUser!.organizationId!, projectId, key, {}));
      await loadForms(projectId, gateId: gateFilter);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('signForm error: $e');
      return 'Could not sign the form.';
    }
  }
  /// 90A. Uploads a proof; the backend stores it in the evidence module and
  /// links it to the form. Null = success.
  Future<String?> uploadFormProofs({
    required String projectId,
    required StatutoryFormRecord form,
    required String filePath,
    required String fileName,
    String? gateFilter,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _withFormKey(form, (key) => _statutoryFormService.uploadProofs(
          currentUser!.organizationId!, projectId, key,
          filePath: filePath, fileName: fileName));
      await loadEvidenceFor(projectId, silent: true);
      await loadForms(projectId, gateId: gateFilter, silent: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('uploadFormProofs error: $e');
      return 'Could not upload the proof.';
    }
  }
  /// Tries the Mongo _id first, then the business formId (e.g. FORM-02) on a 404.
  Future<T> _withFormKey<T>(StatutoryFormRecord form, Future<T> Function(String key) call) async {
    try {
      debugPrint('form key try 1 (id): ${form.id}');
      return await call(form.id);
    } on ApiException catch (e) {
      final msg = e.message.toLowerCase();
      final notFound = (e.statusCode == 404 || msg.contains('not found')) && !msg.contains('route');
      if (!notFound || form.formId.isEmpty || form.formId == form.id) rethrow;
      debugPrint('form key try 2 (formId): ${form.formId}');
      return await call(form.formId);
    }
  }
  /// Saves a draft change (e.g. applicability) and reloads. Null = success.
  Future<String?> updateFormAndReload(String projectId, StatutoryFormRecord form, {String? gateFilter}) async {
    final err = await saveFormDraft(projectId, form);
    await loadForms(projectId, gateId: gateFilter);
    return err;
  }

  /// Uploads evidence (64) with form context, then links it into the form (89).
  Future<String?> attachEvidenceToForm({
    required String projectId,
    required StatutoryFormRecord form,
    required String filePath,
    required String fileName,
    String? gateFilter,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      final res = await _evidenceService.uploadEvidence(
        currentUser!.organizationId!,
        projectId,
        filePath: filePath,
        fileName: fileName,
        contextKind: 'form',
        contextRefId: form.id,
      );
      final data = res['data'];
      final obj = data is Map<String, dynamic>
          ? (data['evidence'] is Map<String, dynamic> ? data['evidence'] as Map<String, dynamic> : data)
          : null;
      final newId = (obj?['_id'] ?? obj?['id'])?.toString();
      if (newId != null) {
        form.evidenceIds = [...form.evidenceIds, newId];
        final err = await saveFormDraft(projectId, form);
        if (err != null) return err;
      }
      await loadEvidenceFor(projectId);
      await loadForms(projectId, gateId: gateFilter);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('attachEvidenceToForm error: $e');
      return 'Could not attach the evidence.';
    }
  }
// --- Defects (91-100) -----------------------------------------------------

  /// 92. [silent] keeps the current list on screen while reloading.
  Future<void> loadDefects(String projectId, {bool silent = false}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      defectsError = orgError;
      notifyListeners();
      return;
    }
    if (!silent) {
      isLoadingDefects = true;
      defectsError = null;
      defects = [];
      notifyListeners();
    }
    try {
      final res = await _defectService.fetchDefects(currentUser!.organizationId!, projectId);
      defects = _listFrom(res['data'], ['defects', 'docs', 'items']).map(DefectRecord.fromJson).toList();
    } on ApiException catch (e) {
      if (e.statusCode != 404) defectsError = e.message;
    } catch (e) {
      debugPrint('loadDefects error: $e');
      defectsError = 'Could not load defects.';
    } finally {
      isLoadingDefects = false;
      notifyListeners();
    }
  }

  /// 93
  Future<void> loadDeletedDefects(String projectId) async {
    if (_requireOrgId() != null) return;
    try {
      final res = await _defectService.fetchDeleted(currentUser!.organizationId!, projectId);
      deletedDefects = _listFrom(res['data'], ['defects', 'docs', 'items']).map(DefectRecord.fromJson).toList();
      notifyListeners();
    } catch (e) {
      debugPrint('loadDeletedDefects error: $e');
    }
  }

  Future<void> _refreshDefects(String projectId) async {
    await Future.wait([loadDefects(projectId, silent: true), loadDeletedDefects(projectId)]);
  }

  /// 91. Null = success.
  Future<String?> raiseDefect(String projectId, Map<String, dynamic> fields,
      List<({String path, String name})> files) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await _defectService.create(currentUser!.organizationId!, projectId, fields, files);
      await _refreshDefects(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('raiseDefect error: $e');
      return 'Could not raise the defect. Check your connection and try again.';
    }
  }

  /// 95. Null = success.
  Future<String?> updateDefectDetails(String projectId, String defectId, Map<String, dynamic> body) =>
      _defectCall(projectId, (org) => _defectService.updateDetails(org, projectId, defectId, body));

  /// 96. Null = success.
  Future<String?> setDefectStatus(String projectId, String defectId, DefectStatus status) =>
      _defectCall(projectId, (org) => _defectService.updateStatus(org, projectId, defectId, status.api));

  /// 97. [stage] is 'before' or 'after'. Null = success.
  Future<String?> addDefectMedia(String projectId, String defectId, String stage,
      List<({String path, String name})> files) =>
      _defectCall(projectId, (org) => _defectService.addMedia(org, projectId, defectId, stage, files));

  /// 98
  Future<String?> deleteDefect(String projectId, String defectId) =>
      _defectCall(projectId, (org) => _defectService.softDelete(org, projectId, defectId));

  /// 99
  Future<String?> recoverDefect(String projectId, String defectId) =>
      _defectCall(projectId, (org) => _defectService.recover(org, projectId, defectId));

  /// 100 — permanent.
  Future<String?> hardDeleteDefect(String projectId, String defectId) =>
      _defectCall(projectId, (org) => _defectService.hardDelete(org, projectId, defectId));

  Future<String?> _defectCall(String projectId, Future<Map<String, dynamic>> Function(String org) call) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await call(currentUser!.organizationId!);
      await _refreshDefects(projectId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('defect call error: $e');
      return 'Something went wrong. Check your connection and try again.';
    }
  }

  // --- Rate master (101-118) -----------------------------------------------

  Future<void> loadRateMaster({bool silent = false}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      rmError = orgError;
      notifyListeners();
      return;
    }
    final org = currentUser!.organizationId!;
    rmError = null;
    if (!silent) {
      isLoadingRm = true;
      notifyListeners();
    }
    try {
      Future<List<Map<String, dynamic>>> list(Future<Map<String, dynamic>> f, List<String> keys) async =>
          _listFrom((await f)['data'], keys);

      final results = await Future.wait([
        list(_rateMasterService.fetchCategories(org), ['categories', 'docs', 'items']),
        list(_rateMasterService.fetchInactiveCategories(org), ['categories', 'docs', 'items']),
        list(_rateMasterService.fetchItems(org), ['items', 'rateMasterItems', 'docs']),
        list(_rateMasterService.fetchInactiveItems(org), ['items', 'rateMasterItems', 'docs']),
      ]);
      rmCategories = results[0].map(RateMasterCategory.fromJson).toList();
      rmInactiveCategories = results[1].map(RateMasterCategory.fromJson).toList();
      rmItems = results[2].map(RateMasterItem.fromJson).toList();
      rmInactiveItems = results[3].map(RateMasterItem.fromJson).toList();
    } on ApiException catch (e) {
      rmError = e.message;
    } catch (e) {
      debugPrint('loadRateMaster error: $e');
      rmError = 'Could not load the rate master.';
    } finally {
      isLoadingRm = false;
      notifyListeners();
    }
  }

  /// Runs a write call, then reloads everything. Null = success.
  Future<String?> _rmCall(Future<Map<String, dynamic>> Function(String org) call) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await call(currentUser!.organizationId!);
      await loadRateMaster();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('rate master call error: $e');
      return 'Something went wrong. Check your connection and try again.';
    }
  }

// categories
  Future<String?> initRmCategories() => _rmCall((o) => _rateMasterService.initCategories(o));
  Future<String?> createRmCategory(String name) =>
      _rmCall((o) => _rateMasterService.createCategory(o, {'categoryName': name.trim()}));
  Future<String?> renameRmCategory(String id, String name) =>
      _rmCall((o) => _rateMasterService.updateCategory(o, id, {'categoryName': name.trim()}));
  Future<String?> deactivateRmCategory(String id) => _rmCall((o) => _rateMasterService.deactivateCategory(o, id));
  Future<String?> recoverRmCategory(String id) => _rmCall((o) => _rateMasterService.recoverCategory(o, id));
  Future<String?> deleteRmCategory(String id) => _rmCall((o) => _rateMasterService.deleteCategory(o, id));

// items
  Future<String?> createRmItem(Map<String, dynamic> body, {String? imagePath, String? imageName}) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    final org = currentUser!.organizationId!;
    try {
      final res = await _rateMasterService.createItem(org, body);
      if (imagePath != null) {
        final data = res['data'];
        final obj = data is Map<String, dynamic>
            ? (data['item'] is Map<String, dynamic> ? data['item'] as Map<String, dynamic> : data)
            : null;
        final id = (obj?['_id'] ?? obj?['id'])?.toString();
        if (id != null) await _rateMasterService.uploadImage(org, id, imagePath, imageName ?? 'image');
      }
      await loadRateMaster();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('createRmItem error: $e');
      return 'Could not create the rate item.';
    }
  }

  Future<String?> updateRmItem(String id, Map<String, dynamic> body, {String? imagePath, String? imageName}) =>
      _rmCall((o) async {
        final res = await _rateMasterService.updateItem(o, id, body);
        if (imagePath != null) await _rateMasterService.uploadImage(o, id, imagePath, imageName ?? 'image');
        return res;
      });

  Future<String?> deactivateRmItem(String id) => _rmCall((o) => _rateMasterService.deactivateItem(o, id));
  Future<String?> recoverRmItem(String id) => _rmCall((o) => _rateMasterService.recoverItem(o, id));
  Future<String?> deleteRmItem(String id) => _rmCall((o) => _rateMasterService.deleteItem(o, id));


  // --- Formula categories (119-128) -----------------------------------------

  Future<void> loadFormulaCategories() async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      fcError = orgError;
      notifyListeners();
      return;
    }
    final org = currentUser!.organizationId!;
    isLoadingFc = true;
    fcError = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _formulaCategoryService.fetchActive(org),
        _formulaCategoryService.fetchInactive(org),
      ]);
      const keys = ['categories', 'docs', 'items'];
      fcCategories = _listFrom(results[0]['data'], keys).map(FormulaCategoryRecord.fromJson).toList();
      fcInactive = _listFrom(results[1]['data'], keys).map(FormulaCategoryRecord.fromJson).toList();
    } on ApiException catch (e) {
      fcError = e.message;
    } catch (e) {
      debugPrint('loadFormulaCategories error: $e');
      fcError = 'Could not load formula categories.';
    } finally {
      isLoadingFc = false;
      notifyListeners();
    }
  }

  Future<String?> _fcCall(Future<Map<String, dynamic>> Function(String org) call) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    try {
      await call(currentUser!.organizationId!);
      await loadFormulaCategories();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('formula category call error: $e');
      return 'Something went wrong. Check your connection and try again.';
    }
  }

  Future<String?> initFormulaLibrary() => _fcCall((o) => _formulaCategoryService.init(o));
  Future<String?> createFormulaCategory(Map<String, dynamic> body) =>
      _fcCall((o) => _formulaCategoryService.create(o, body));
  Future<String?> updateFormulaCategory(String id, Map<String, dynamic> body) =>
      _fcCall((o) => _formulaCategoryService.update(o, id, body));
  Future<String?> deactivateFormulaCategory(String id) => _fcCall((o) => _formulaCategoryService.deactivate(o, id));
  Future<String?> recoverFormulaCategory(String id) => _fcCall((o) => _formulaCategoryService.recover(o, id));
  Future<String?> deleteFormulaCategory(String id) => _fcCall((o) => _formulaCategoryService.delete(o, id));

  /// NOW ASYNC — breaking change. AuthScreen's call site needs to
  /// `await` this and handle Future<String?>.
  ///
  /// Calls POST /api/organization/v1/register (creates a brand-new org
  /// + its owner user in one call), then immediately calls the real
  /// login() with the same credentials to establish a session — the
  /// register response has no `token`/cookie, so without this the
  /// person would appear "signed up" locally but not actually logged
  /// in against the backend.
  ///
  /// NOTE: the org-register endpoint doesn't take a `role` param — the
  /// person created this way is always the org's owner. `role` is kept
  /// in the signature only so it doesn't break other callers; it's
  /// unused for this call.
  Future<String?> signUp({
    required String name,
    required String email,
    required UserRole role,
    required String password,
    required String confirmPassword,
    required String organizationName,
    String? phone,
  }) async {
    if (password != confirmPassword) return 'Passwords do not match.';
    if (organizationName.trim().isEmpty) return 'Organization name is required.';

    try {
      await _organizationService.registerOrganization(
        userName: name.trim(),
        email: email.trim(),
        password: password,
        organizationName: organizationName.trim(),
        phone: phone,
      );
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not create the organization. Check your connection and try again.';
    }

    // Org + owner created — now actually log in to get a real session
    // and populate currentUser.organizationId.
    return login(email.trim(), password);
  }

  /// Used by an admin adding a teammate from the Users page.
  /// Returns null on success, or an error message on failure.
  ///
  /// NOW ASYNC — this is a breaking change to the method signature.
  /// add_user_dailog.dart's call site needs to `await` this and handle
  /// the Future<String?> instead of a plain String?.
  ///
  /// Calls the real register endpoint. Requires currentUser to have a
  /// real organizationId — which today it won't, since login/signUp are
  /// still local-only. Until login is also wired to the API, this will
  /// fail with the "No organization" message below for every real user.
  Future<String?> addUser({
    required String name,
    required String email,
    required UserRole role,
    required String tempPassword,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (users.any((u) => u.email.toLowerCase() == normalized)) {
      return 'A user with that email already exists.';
    }

    final organizationId = currentUser?.organizationId;
    if (organizationId == null || organizationId.isEmpty) {
      return 'No organization found for the current user. '
          'This account needs to be logged in via the real backend '
          '(not the local dev user) before you can add teammates.';
    }

    try {
      final res = await _authService.register(
        name: name.trim(),
        email: email.trim(),
        password: tempPassword,
        role: role.name,
        organizationId: organizationId,
      );
      final data = res['data'] as Map<String, dynamic>?;
      final user = data != null ? _userFromApi(data) : AppUser(
        id: 'u${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
        role: role,
        password: '',
        lastLogin: 'Never',
        organizationId: organizationId,
      );
      users.add(user);
      await _storage.saveUsers(users);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not create the user. Check your connection and try again.';
    }
  }

  /// NOTE: there is no documented endpoint to deactivate/reactivate a
  /// user. This still only flips the flag locally (and will be
  /// overwritten the next time fetchUsers() runs against the real
  /// backend) — wire this to a real endpoint once one exists.
  void toggleUserActive(String userId) {
    final user = users.firstWhere((u) => u.id == userId);
    user.active = !user.active;
    _storage.saveUsers(users);
    usersError = 'Deactivate/reactivate isn\'t backed by the API yet — '
        'change is local only and will be lost on refresh.';
    notifyListeners();
  }

  /// 3. POST /api/auth/v1/forgot-password
  /// Returns null on success (per the API, this is always a generic
  /// "if that email is registered..." message, even if it isn't — so a
  /// non-null return here means a network/server error, not "not found").
  Future<String?> forgotPassword(String email) async {
    try {
      await _authService.forgotPassword(email.trim());
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not send the reset email. Check your connection and try again.';
    }
  }

  /// 4. POST /api/auth/v1/reset-password/:userId/:token
  Future<String?> resetPassword({
    required String userId,
    required String token,
    required String newPassword,
  }) async {
    try {
      await _authService.resetPassword(userId: userId, token: token, newPassword: newPassword);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not reset the password. The link may have expired.';
    }
  }

  /// 6. GET /api/auth/v1/me
  /// Refreshes currentUser from the backend using the existing session
  /// cookie — handy on app resume to confirm the session is still valid
  /// and pick up any changes made elsewhere.
  Future<void> refreshCurrentUser() async {
    try {
      final res = await _authService.me();
      final data = res['data'] as Map<String, dynamic>?;
      // if (data != null) currentUser = _userFromApi(data);
      if (data != null) {
        currentUser = _userFromApi(data);
        _captureIdentity(data);
      }
      notifyListeners();
    } catch (_) {
      // Session likely expired — leave currentUser as-is; caller can
      // check isLoggedIn / prompt re-login if a subsequent call 401s.
    }
  }

  /// 8. PUT /api/auth/v1/:organizationId/:userId/profile-image
  /// Returns null on success, or an error message on failure.
  Future<String?> updateProfileImage(File file) async {
    final orgId = currentUser?.organizationId;
    final userId = currentUser?.id;
    if (orgId == null || userId == null) {
      return 'You need to be logged in to update your profile image.';
    }
    try {
      await _authService.updateProfileImage(
        organizationId: orgId,
        userId: userId,
        file: file,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not upload the image. Check your connection and try again.';
    }
  }

  /// 7. POST /api/auth/v1/logout
  /// Clears the server-side session (cookie) as well as local state.
  Future<void> logout() async {
    try {
      await _authService.logout();
    } catch (_) {
      // Best-effort: log out locally regardless of network failure.
    }
    currentUser = null;
    currentUserRole = null;
    currentUserReg = null;
    notifyListeners();
  }

  // --- Organization endpoints (11-14) -----------------------------------

  /// 11. GET /api/organization/v1/
  Future<void> fetchOrganizations() async {
    isLoadingOrganizations = true;
    organizationsError = null;
    notifyListeners();
    try {
      final res = await _organizationService.fetchOrganizations();
      final raw = res['data'];
      final list = raw is List ? raw.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
      organizations = list.map(Organization.fromJson).toList();
    } on ApiException catch (e) {
      organizationsError = e.message;
    } catch (e) {
      organizationsError = 'Could not load organizations.';
    } finally {
      isLoadingOrganizations = false;
      notifyListeners();
    }
  }

  /// 12. GET /api/organization/v1/:id
  Future<void> fetchOrganization(String id) async {
    isLoadingOrganizations = true;
    organizationsError = null;
    notifyListeners();
    try {
      final res = await _organizationService.fetchOrganization(id);
      final data = res['data'] as Map<String, dynamic>?;
      currentOrganization = data != null ? Organization.fromJson(data) : null;
    } on ApiException catch (e) {
      organizationsError = e.message;
    } catch (e) {
      organizationsError = 'Could not load the organization.';
    } finally {
      isLoadingOrganizations = false;
      notifyListeners();
    }
  }

  /// 13. PATCH /api/organization/v1/:id
  /// Returns null on success, or an error message on failure.
  Future<String?> updateOrganization({
    required String id,
    String? name,
    String? contactEmail,
    String? phone,
  }) async {
    try {
      final res = await _organizationService.updateOrganization(
        id: id,
        name: name,
        contactEmail: contactEmail,
        phone: phone,
      );
      final data = res['data'] as Map<String, dynamic>?;
      if (data != null) {
        final updated = Organization.fromJson(data);
        if (currentOrganization?.id == id) currentOrganization = updated;
        final idx = organizations.indexWhere((o) => o.id == id);
        if (idx != -1) organizations[idx] = updated;
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not update the organization.';
    }
  }
  /// 13A. PUT /api/organization/v1/:organizationId/image
  /// Returns null on success, or an error message on failure.
  Future<String?> updateOrganizationLogo(File file) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _organizationService.updateLogo(currentUser!.organizationId!, file);
      await fetchOrganization(currentUser!.organizationId!); // reload to get the new logo
      logoVersion++;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not upload the logo.';
    }
  }
  /// 14. DELETE /api/organization/v1/:id
  /// Returns null on success, or an error message on failure.
  Future<String?> deleteOrganization(String id) async {
    try {
      await _organizationService.deleteOrganization(id);
      organizations.removeWhere((o) => o.id == id);
      if (currentOrganization?.id == id) currentOrganization = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not delete the organization.';
    }
  }

  // --- Project endpoints (15-20) ----------------------------------------
  //
  // All of these need currentUser.organizationId — same caveat as
  // addUser(): if you're not logged in with a real account, these will
  // return the "No organization found" style error instead of guessing.

  String? _requireOrgId() {
    final orgId = currentUser?.organizationId;
    if (orgId == null || orgId.isEmpty) {
      return 'No organization found for the current user. Please log in again.';
    }
    return null;
  }

  /// 16. POST /api/projects/v1/:organizationId
  /// Used by NewProjectScreen. Returns null + populated `data` on
  /// success, or an error message on failure.
  ///
  /// NOTE: `status` is deliberately NOT sent — your local ProjectStatus
  /// enum includes `draft`, which isn't a valid backend status
  /// (Planning | Active | On Hold | Completed). Omitting it lets the
  /// backend apply its own default ("Planning") rather than sending an
  /// invalid value.
  Future<({String? error, Map<String, dynamic>? data})> createProject({
    required String projectName,
    required String projectType,
    required String clientName,
    required String siteAddress,
    required double builtUpArea,
    required int numberOfFloors,
    required DateTime startDate,
    String? basement,
    double? plotArea,
    String? plotDimensions,
    String? facingDirection,
    DateTime? plannedCompletion,
    String? mainContractor,
    String? contractorMobile,
    String? clientMobile,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return (error: orgError, data: null);

    try {
      final res = await _projectService.createProject(currentUser!.organizationId!, {
        'projectName': projectName,
        'projectType': projectType,
        'clientName': clientName,
        'siteAddress': siteAddress,
        'builtUpArea': builtUpArea,
        'numberOfFloors': numberOfFloors,
        'startDate': startDate.toIso8601String(),
        if (basement != null) 'basement': basement,
        if (plotArea != null) 'plotArea': plotArea,
        if (plotDimensions != null) 'plotDimensions': plotDimensions,
        if (facingDirection != null) 'facingDirection': facingDirection,
        if (plannedCompletion != null) 'plannedCompletion': plannedCompletion.toIso8601String(),
        if (mainContractor != null) 'mainContractor': mainContractor,
        if (contractorMobile != null) 'contractorMobile': contractorMobile,
        if (clientMobile != null) 'clientMobile': clientMobile,
      });
      return (error: null, data: res['data'] as Map<String, dynamic>?);
    } on ApiException catch (e) {
      return (error: e.message, data: null);
    } catch (e) {
      return (error: 'Could not create the project. Check your connection and try again.', data: null);
    }
  }

  /// 15. GET /api/projects/v1/:organizationId
  Future<void> fetchProjects({Map<String, dynamic>? query}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      projectsError = orgError;
      notifyListeners();
      return;
    }

    isLoadingProjects = true;
    projectsError = null;
    notifyListeners();
    try {
      final res = await _projectService.fetchProjects(currentUser!.organizationId!, query: query);

      final data = res['data'];
      final raw = data is Map
          ? (data['projects'] ?? data['docs'] ?? data['items'] ?? data['data'])
          : data;
      final list = raw is List ? raw.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
      apiProjects = list.map(ProjectRecord.fromJson).toList();
    } on ApiException catch (e) {
      projectsError = e.message;
    } catch (e) {
      projectsError = 'Could not load projects.';
    } finally {
      isLoadingProjects = false;
      notifyListeners();
    }
  }

  /// 17. GET /api/projects/v1/:organizationId/dropdown
  Future<void> fetchProjectsDropdown() async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      projectsError = orgError;
      notifyListeners();
      return;
    }
    try {
      final res = await _projectService.fetchProjectsDropdown(currentUser!.organizationId!);
      final raw = res['data'];
      final list = raw is List ? raw.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
      projectsDropdown = list.map(ProjectDropdownItem.fromJson).toList();
      notifyListeners();
    } catch (_) {
      // Best-effort — a dropdown failing silently is less disruptive
      // than blocking whatever screen is using it.
    }
  }

  /// 18. GET /api/projects/v1/:organizationId/:projectId
  Future<void> fetchProject(String projectId) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      projectsError = orgError;
      notifyListeners();
      return;
    }

    isLoadingProjects = true;
    projectsError = null;
    notifyListeners();
    try {
      final res = await _projectService.fetchProject(currentUser!.organizationId!, projectId);
      final data = res['data'] as Map<String, dynamic>?;
      currentProjectRecord = data != null ? ProjectRecord.fromJson(data) : null;
    } on ApiException catch (e) {
      projectsError = e.message;
    } catch (e) {
      projectsError = 'Could not load the project.';
    } finally {
      isLoadingProjects = false;
      notifyListeners();
    }
  }

  /// 19. PATCH /api/projects/v1/:organizationId/:projectId
  /// [fields] can include any creation field plus `isActive`.
  /// Returns null on success, or an error message on failure.
  Future<String?> updateProject(String projectId, Map<String, dynamic> fields) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;
    if (projectId.isEmpty) return 'Missing project ID. Please refresh and try again.';

    try {
      final res = await _projectService.updateProject(currentUser!.organizationId!, projectId, fields);
      debugPrint('updateProject response: $res'); // check the real shape once

      final data = res['data'];
      final obj = data is Map<String, dynamic>
          ? (data['project'] is Map<String, dynamic> ? data['project'] as Map<String, dynamic> : data)
          : null;

      // Only trust the response if it is a full project record.
      if (obj != null && (obj['_id'] ?? obj['id']) != null && obj['projectName'] != null) {
        final updated = ProjectRecord.fromJson(obj);
        if (currentProjectRecord?.id == projectId) currentProjectRecord = updated;
        final idx = apiProjects.indexWhere((p) => p.id == projectId);
        if (idx != -1) apiProjects[idx] = updated;
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not update the project.';
    }
  }

  /// 20. DELETE /api/projects/v1/:organizationId/:projectId (soft delete)
  /// Returns null on success, or an error message on failure.
  Future<String?> deleteProject(String projectId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _projectService.deleteProject(currentUser!.organizationId!, projectId);
      apiProjects.removeWhere((p) => p.id == projectId);
      if (currentProjectRecord?.id == projectId) currentProjectRecord = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not delete the project.';
    }
  }

  // --- Material category endpoints (21-29) -------------------------------

  /// 21. GET /api/material-category/v1/:organizationId
  Future<void> fetchMaterialCategories({String? search}) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      materialCategoriesError = orgError;
      notifyListeners();
      return;
    }

    isLoadingMaterialCategories = true;
    materialCategoriesError = null;
    notifyListeners();
    try {
      final res = await _materialCategoryService.fetchCategories(
        currentUser!.organizationId!,
        search: search,
        isActive: true,
      );
      print('response of fetchCategories: $res');
      // Doc shows data as { categories } for this endpoint specifically
      // (unlike most others, which return data as a bare list) — handle
      // both shapes defensively in case that's a doc typo.
      final data = res['data'];
      final raw = data is Map ? data['categories'] : data;
      final list = raw is List ? raw.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
      materialCategories = list.map(MaterialCategory.fromJson).toList();
    } on ApiException catch (e) {
      materialCategoriesError = e.message;
    } catch (e) {
      materialCategoriesError = 'Could not load material categories.';
    } finally {
      isLoadingMaterialCategories = false;
      notifyListeners();
    }
  }

  /// 22. GET /api/material-category/v1/:organizationId/inactive
  Future<void> fetchInactiveMaterialCategories() async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      materialCategoriesError = orgError;
      notifyListeners();
      return;
    }
    try {
      final res = await _materialCategoryService.fetchInactiveCategories(currentUser!.organizationId!);
      final raw = res['data'];
      final list = raw is List ? raw.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
      inactiveMaterialCategories = list.map(MaterialCategory.fromJson).toList();
      notifyListeners();
    } catch (e) {
      materialCategoriesError = e is ApiException ? e.message : 'Could not load inactive categories.';
      notifyListeners();
    }
  }

  /// 23. GET /api/material-category/v1/:organizationId/dropdown
  Future<void> fetchMaterialCategoriesDropdown() async {
    final orgError = _requireOrgId();
    if (orgError != null) return;
    try {
      final res = await _materialCategoryService.fetchCategoriesDropdown(currentUser!.organizationId!);
      final raw = res['data'];
      final list = raw is List ? raw.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
      materialCategoriesDropdown = list.map(MaterialCategory.fromJson).toList();
      notifyListeners();
    } catch (_) {
      // Best-effort — same reasoning as projectsDropdown.
    }
  }

  /// 24. POST /api/material-category/v1/:organizationId
  /// Returns null on success, or an error message on failure.
  Future<String?> createMaterialCategory({
    required String categoryName,
    String? code,
    String? description,
    String? icon,
    String? color,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialCategoryService.createCategory(
        currentUser!.organizationId!,
        categoryName: categoryName,
        code: code,
        description: description,
        icon: icon,
        color: color,
      );
      await fetchMaterialCategories(); // reload so the list matches the server
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not create the category.';
    }
  }

  /// 25. GET /api/material-category/v1/:organizationId/:categoryId
  /// Not used by the list/manage UI (which edits from the already-loaded
  /// list), but included for completeness — e.g. deep-linking straight to
  /// one category.
  Future<MaterialCategory?> fetchMaterialCategory(String categoryId) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      materialCategoriesError = orgError;
      notifyListeners();
      return null;
    }
    try {
      final res = await _materialCategoryService.fetchCategory(currentUser!.organizationId!, categoryId);
      final data = res['data'] as Map<String, dynamic>?;
      return data != null ? MaterialCategory.fromJson(data) : null;
    } catch (e) {
      materialCategoriesError = e is ApiException ? e.message : 'Could not load the category.';
      notifyListeners();
      return null;
    }
  }

  /// 26. PATCH /api/material-category/v1/:organizationId/:categoryId
  /// [fields] can include categoryName, code, description, icon, color,
  /// isActive. Returns null on success, or an error message on failure.
  Future<String?> updateMaterialCategory(String categoryId, Map<String, dynamic> fields) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialCategoryService.updateCategory(currentUser!.organizationId!, categoryId, fields);
      await fetchMaterialCategories();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not update the category.';
    }
  }

  /// 27. DELETE /api/material-category/v1/:organizationId/:categoryId
  /// Soft delete — moves it from the active list to the inactive list.
  /// Returns null on success, or an error message on failure.
  Future<String?> softDeleteMaterialCategory(String categoryId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialCategoryService.softDeleteCategory(currentUser!.organizationId!, categoryId);
      await Future.wait([
        fetchMaterialCategories(),
        fetchInactiveMaterialCategories(),
      ]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not delete the category.';
    }
  }

  /// 28. DELETE /api/material-category/v1/:organizationId/:categoryId/hard-delete
  /// PERMANENT — also deletes every material item under this category.
  /// No undo. UI calling this must confirm this explicitly and separately
  /// from the normal (soft) delete confirmation.
  /// Returns null on success, or an error message on failure.
  Future<String?> hardDeleteMaterialCategory(String categoryId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialCategoryService.hardDeleteCategory(currentUser!.organizationId!, categoryId);
      materialCategories.removeWhere((c) => c.id == categoryId);
      inactiveMaterialCategories.removeWhere((c) => c.id == categoryId);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not permanently delete the category.';
    }
  }

  /// 29. PUT /api/material-category/v1/:organizationId/:categoryId/recover
  /// Moves a category from the inactive list back to the active list.
  /// Returns null on success, or an error message on failure.
  Future<String?> recoverMaterialCategory(String categoryId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialCategoryService.recoverCategory(currentUser!.organizationId!, categoryId);
      await Future.wait([
        fetchMaterialCategories(),
        fetchInactiveMaterialCategories(),
      ]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not recover the category.';
    }
  }

  // --- Material item endpoints (30-39) ------------------------------------

  /// 30. GET /api/material-items/v1/:organizationId
  Future<void> fetchMaterialItems({
    String? categoryId,
    String? status,
    String? search,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      materialItemsError = orgError;
      notifyListeners();
      return;
    }

    isLoadingMaterialItems = true;
    materialItemsError = null;
    notifyListeners();
    try {
      final res = await _materialItemService.fetchItems(
        currentUser!.organizationId!,
        categoryId: categoryId,
        status: status,
        search: search,
        isActive: true,
        limit: 100, // API default is 20 per page
      );
      debugPrint('response of fetchItems: $res');
      final list = _listFrom(res['data'], ['items', 'materialItems']);
      materialItems = list.map(MaterialItem.fromJson).toList();
    } on ApiException catch (e) {
      materialItemsError = e.message;
    } catch (e) {
      materialItemsError = 'Could not load material items.';
    } finally {
      isLoadingMaterialItems = false;
      notifyListeners();
    }
  }

  /// 31. GET /api/material-items/v1/:organizationId/inactive
  Future<void> fetchInactiveMaterialItems() async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      materialItemsError = orgError;
      notifyListeners();
      return;
    }
    try {
      final res = await _materialItemService.fetchInactiveItems(currentUser!.organizationId!);
      final raw = res['data'];
      final list = _listFrom(res['data'], ['items', 'materialItems']);
      inactiveMaterialItems = list.map(MaterialItem.fromJson).toList();      inactiveMaterialItems = list.map(MaterialItem.fromJson).toList();
      notifyListeners();
    } catch (e) {
      materialItemsError = e is ApiException ? e.message : 'Could not load inactive items.';
      notifyListeners();
    }
  }

  /// 32. POST /api/material-items/v1/:organizationId
  /// Returns null on success, or an error message on failure.
  Future<String?> createMaterialItem({
    required String categoryId,
    required String productName,
    String? brand,
    required String unit,
    required double currentRate,
    String? status,
    String? source,
    String? notes,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialItemService.createItem(
        currentUser!.organizationId!,
        categoryId: categoryId,
        productName: productName,
        brand: brand,
        unit: unit,
        currentRate: currentRate,
        status: status,
        source: source,
        notes: notes,
      );
      await fetchMaterialItems(); // reload so the list always matches the server
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not create the material item.';
    }
  }

  /// 33. PATCH /api/material-items/v1/:organizationId/recover (bulk)
  /// Recovers multiple inactive items by ID, ref number, or date range.
  /// Returns null on success, or an error message on failure.
  Future<String?> recoverMaterialItemsBulk({
    List<String>? itemIds,
    List<String>? refNos,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialItemService.recoverItemsBulk(
        currentUser!.organizationId!,
        itemIds: itemIds,
        refNos: refNos,
        fromDate: fromDate,
        toDate: toDate,
      );
      // Simplest correct refresh after a bulk operation whose exact
      // membership we don't track item-by-item locally.
      await fetchMaterialItems();
      await fetchInactiveMaterialItems();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not recover the selected items.';
    }
  }

  /// 34. GET /api/material-items/v1/:organizationId/:categoryId/dropdown
  Future<void> fetchMaterialItemsDropdown(String categoryId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return;
    try {
      final res = await _materialItemService.fetchItemsDropdown(currentUser!.organizationId!, categoryId);
      final raw = res['data'];
      final list = _listFrom(res['data'], ['items', 'materialItems']);
      materialItemsDropdown = list.map(MaterialItem.fromJson).toList();      materialItemsDropdown = list.map(MaterialItem.fromJson).toList();
      notifyListeners();
    } catch (_) {
      // Best-effort, same reasoning as the other dropdown fetches.
    }
  }

  /// 35. GET /api/material-items/v1/:organizationId/:itemId
  Future<MaterialItem?> fetchMaterialItem(String itemId) async {
    final orgError = _requireOrgId();
    if (orgError != null) {
      materialItemsError = orgError;
      notifyListeners();
      return null;
    }
    try {
      final res = await _materialItemService.fetchItem(currentUser!.organizationId!, itemId);
      final data = res['data'] as Map<String, dynamic>?;
      final obj = _obj(res['data'], ['item']);
      return obj != null ? MaterialItem.fromJson(obj) : null;    } catch (e) {
      materialItemsError = e is ApiException ? e.message : 'Could not load the material item.';
      notifyListeners();
      return null;
    }
  }

  /// 36. PATCH /api/material-items/v1/:organizationId/:itemId
  /// [fields] can include categoryId, productName, brand, unit,
  /// currentRate, status, source, notes, isActive.
  /// Returns null on success, or an error message on failure.
  Future<String?> updateMaterialItem(String itemId, Map<String, dynamic> fields) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      final res = await _materialItemService.updateItem(currentUser!.organizationId!, itemId, fields);
      final data = res['data'] as Map<String, dynamic>?;
      final obj = _obj(res['data'], ['item']);
      if (obj != null) {
        final updated = MaterialItem.fromJson(obj);
        final idx = materialItems.indexWhere((i) => i.id == itemId);
        if (idx != -1) materialItems[idx] = updated;
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not update the material item.';
    }
  }

  /// 37. DELETE /api/material-items/v1/:organizationId/:itemId
  /// Soft delete — moves it from the active list to the inactive list.
  /// Returns null on success, or an error message on failure.
  Future<String?> softDeleteMaterialItem(String itemId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialItemService.softDeleteItem(currentUser!.organizationId!, itemId);
      final idx = materialItems.indexWhere((i) => i.id == itemId);
      if (idx != -1) {
        final item = materialItems.removeAt(idx);
        item.isActive = false;
        inactiveMaterialItems.add(item);
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not delete the material item.';
    }
  }

  /// 38. DELETE /api/material-items/v1/:organizationId/:itemId/hard-delete
  /// PERMANENT. No undo. Confirm heavily before calling this.
  /// Returns null on success, or an error message on failure.
  Future<String?> hardDeleteMaterialItem(String itemId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      await _materialItemService.hardDeleteItem(currentUser!.organizationId!, itemId);
      materialItems.removeWhere((i) => i.id == itemId);
      inactiveMaterialItems.removeWhere((i) => i.id == itemId);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not permanently delete the material item.';
    }
  }

  /// 39. PUT /api/material-items/v1/:organizationId/:itemId/recover
  /// Returns null on success, or an error message on failure.
  Future<String?> recoverMaterialItem(String itemId) async {
    final orgError = _requireOrgId();
    if (orgError != null) return orgError;

    try {
      final res = await _materialItemService.recoverItem(currentUser!.organizationId!, itemId);
      final obj = _obj(res['data'], ['item']);
      final idx = inactiveMaterialItems.indexWhere((i) => i.id == itemId);
      if (idx != -1) {
        final item = obj != null ? MaterialItem.fromJson(obj) : inactiveMaterialItems[idx];
        item.isActive = true;
        inactiveMaterialItems.removeAt(idx);
        materialItems.add(item);
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not recover the material item.';
    }
  }

  void toggleSopItem(String categoryId, String itemId, bool checked) {
    final category = sopCategories.firstWhere((c) => c.id == categoryId);
    final item = category.items.firstWhere((i) => i.id == itemId);
    item.checked = checked;
    _storage.saveSop(sopCategories);
    notifyListeners();
  }

  void resetSopCategory(String categoryId) {
    final category = sopCategories.firstWhere((c) => c.id == categoryId);
    for (final item in category.items) {
      item.checked = false;
    }
    _storage.saveSop(sopCategories);
    notifyListeners();
  }

  AppUser _devUser() {
    for (final u in users) {
      if (u.role.name == 'admin') return u;
    }
    if (users.isNotEmpty) return users.first;

    final role = UserRole.values.firstWhere(
          (r) => r.name == 'admin',
      orElse: () => UserRole.values.first,
    );
    return AppUser(
      id: 'dev-user',
      name: 'Dev User',
      email: 'dev@civilmind.local',
      role: role,
      password: '',
      lastLogin: 'Today',
    );
  }

  void _captureIdentity(Map<String, dynamic> raw) {
    final j = _unwrapUser(raw);
    currentUserRole = j['role']?.toString();
    // use whatever your backend actually calls it
    currentUserReg = (j['registrationNo'] ?? j['registrationNumber'] ?? j['regNo'])?.toString();
  }

  /// Pulls the new evidence IDs out of a 66A / 64 response's `data`.
  /// Handles: a list, {evidences|evidence|files|items|docs: [...]}, or a single object.
  List<String> _evidenceIdsFrom(dynamic data) {
    Iterable items;
    if (data is List) {
      items = data;
    } else if (data is Map) {
      final l = data['evidences'] ?? data['evidence'] ?? data['files'] ?? data['items'] ?? data['docs'];
      items = l is List ? l : [data];
    } else {
      return [];
    }
    return items
        .whereType<Map>()
        .map((m) => (m['_id'] ?? m['id'])?.toString())
        .whereType<String>()
        .toList();
  }

}