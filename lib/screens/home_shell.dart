import 'package:civil_mind_pro/screens/formula_library.dart';
import 'package:civil_mind_pro/screens/inactive_material_item_page.dart';
import 'package:civil_mind_pro/screens/labour_ledger_page.dart' hide AppColors;
import 'package:civil_mind_pro/screens/organizations_list_page.dart';
import 'package:civil_mind_pro/screens/project_classification_screen.dart';
import 'package:civil_mind_pro/screens/projects_screen.dart';
import 'package:civil_mind_pro/screens/rate_card_view.dart';
import 'package:civil_mind_pro/screens/rate_master_screen.dart';
import 'package:civil_mind_pro/screens/statutory_forms_screen.dart';
import 'package:civil_mind_pro/screens/user_page.dart';
import 'package:civil_mind_pro/user_role.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../boq/boq_state.dart';
import '../theme/app_theme.dart';
import '../widgets/api_configuration.dart';
import 'Inspection_lots_screen.dart';
import 'audit_backend_screen.dart';
import 'boq_generator_screen.dart';
import 'boq_viewer_screen.dart';
import 'budget_tracker_screen.dart';
import 'compliance_dashboard_screen.dart';
import 'compliance_portfolio_screen.dart';
import 'compliance_state.dart';
import 'cost_caliculator.dart';
import 'cross_cutting_controls_screen.dart';
import 'dashboard_screen.dart';
import 'defectlogger_page.dart';
import 'evidence_vault_screen.dart';
import 'legal_sources_screen.dart';
import 'lifecycle_gates_screen.dart';
import 'machinery_screen.dart';
import 'manage_material_category_page.dart';
import 'sop_page.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

/// Every destination in the app. Add new screens here first, then
/// wire them into `_title` / `_body` below, and finally add a
/// `_navItem` under the right section in `_Sidebar`.
enum AppPage {
  dashboard,
  projects,
  boqGenerator,
  boqViewer,
  rateMaster,
  users,
  sopChecklists,
  machineryDatabase,
  // --- Compliance (SiteOps Compliance Engine) ---
  complianceDashboard,
  projectClassification,
  lifecycleGates,
  inspectionLots,
  evidenceVault,
  stopNcrRfiChange,
  legalSourcesStandards,
  statutoryForms,
  auditBackend,
  budgetTracker,
  labourLedger,
  defectLogger,
  rateCard,
  formulaLibrary,
  costCalculator,
  organizationsList,
  materialCategory,
  inactiveMaterialItems
}

class HomeShell extends StatefulWidget {
  final AppState appState;
  final BoqState boqState;
  const HomeShell({super.key, required this.appState, required this.boqState});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  AppPage page = AppPage.dashboard;

  /// One compliance session shared by every compliance page.
  final ComplianceState compliance = ComplianceState();

  @override
  void initState() {
    super.initState();
    // Load the current organization (name + logo) for the sidebar header.
    // Deferred to after the first frame because fetchOrganization() calls
    // notifyListeners() synchronously, which can trigger a
    // "setState called during build" error if done directly in initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final orgId = widget.appState.currentUser?.organizationId;
      if (orgId != null && orgId.isNotEmpty) {
        widget.appState.fetchOrganization(orgId);
      }
    });
  }

  @override
  void dispose() {
    compliance.dispose();
    super.dispose();
  }

  void _go(AppPage p) => setState(() => page = p);

  Future<void> _changeLogo() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    final err = await widget.appState.updateOrganizationLogo(File(picked.path));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Logo updated')),
    );
  }
  String get _title {
    switch (page) {
      case AppPage.dashboard:
        return 'Dashboard';
      case AppPage.projects:
        return 'Projects';
      case AppPage.boqGenerator:
        return 'BOQ Generator';
      case AppPage.boqViewer:
        return 'BOQ Viewer';
      case AppPage.rateMaster:
        return 'Rate Master';
      case AppPage.users:
        return 'Users';
      case AppPage.machineryDatabase:
        return 'Machinery Database';
      case AppPage.sopChecklists:
        return 'SOP Checklists';
      case AppPage.complianceDashboard:
        return 'Compliance Dashboard';
      case AppPage.projectClassification:
        return 'Project Classification';
      case AppPage.lifecycleGates:
        return 'Lifecycle Gates';
      case AppPage.inspectionLots:
        return 'Inspection Lots';
      case AppPage.evidenceVault:
        return 'Evidence Vault';
      case AppPage.stopNcrRfiChange:
        return 'STOP / NCR / RFI / Change';
      case AppPage.legalSourcesStandards:
        return 'Legal Sources & Standards';
      case AppPage.statutoryForms:
        return 'Statutory Forms';
      case AppPage.auditBackend:
        return 'Audit & Backend';
      case AppPage.budgetTracker:
        return 'Budget Tracker';
      case AppPage.labourLedger:
        return 'Labour Ledger';
      case AppPage.defectLogger:
        return 'Defect Logger';
      case AppPage.rateCard:
        return 'Rate Card';
      case AppPage.formulaLibrary:
        return 'Formula Library';
      case AppPage.costCalculator:
        return 'Cost Calculator';
      case AppPage.organizationsList:
        return 'Organizations';
      case AppPage.materialCategory:
        return 'Material Category';
      case AppPage.inactiveMaterialItems:
        return 'Inactive Material Items';
    }
  }

  Widget _body() {
    switch (page) {
      case AppPage.dashboard:
        return DashboardScreen(boqState: widget.boqState, appState: widget.appState);
      case AppPage.projects:
        return ProjectsScreen(boqState: widget.boqState, appState: widget.appState);
      case AppPage.boqGenerator:
        return BoqGeneratorScreen(boqState: widget.boqState);
      case AppPage.boqViewer:
        return BoqViewerScreen(boqState: widget.boqState);
      case AppPage.rateMaster:
        return RateMasterScreen(appState: widget.appState);
      case AppPage.users:
        return UsersPage(appState: widget.appState);
      case AppPage.machineryDatabase:
        return MachineryScreen();
      case AppPage.sopChecklists:
        return SopPage(appState: widget.appState);

    // --- Compliance ---
      case AppPage.complianceDashboard:
        return CompliancePortfolioLive(
          states: {'current': compliance},   // your existing ComplianceState object
          onOpenProject: (id) {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Project Compliance')),
                body: ComplianceDashboardScreen(state: compliance),
              ),
            ));
          },
        );
      case AppPage.projectClassification:
        return ProjectClassificationScreen(state: compliance, appState: widget.appState);
      case AppPage.lifecycleGates:
        return LifecycleGatesScreen(state: compliance, appState: widget.appState);
      case AppPage.inspectionLots:
        return InspectionLotsScreen(state: compliance, appState: widget.appState);
      case AppPage.evidenceVault:
        return EvidenceVaultScreen(state: compliance, appState: widget.appState);
      case AppPage.stopNcrRfiChange:
        return CrossCuttingControlsScreen(state: compliance, appState: widget.appState);
      case AppPage.legalSourcesStandards:
        return LegalSourcesScreen(state: compliance, appState: widget.appState);
      case AppPage.statutoryForms:
        return StatutoryFormsScreen(state: compliance, appState: widget.appState);
      case AppPage.auditBackend:
        return AuditBackendScreen(state: compliance);
      case AppPage.budgetTracker:
        return BudgetTrackerScreen(appState: widget.appState, boqState: widget.boqState);
      case AppPage.labourLedger:
      // Now takes appState (same pattern as the other API-backed pages).
        return LabourLedgerScreen(appState: widget.appState);
      case AppPage.defectLogger:
        return DefectLoggerScreen(appState: widget.appState);
      case AppPage.rateCard:
        return RateCardView(appState: widget.appState);
      case AppPage.formulaLibrary:
        return FormulaLibraryPage(appState: widget.appState);
      case AppPage.costCalculator:
        return CostCalculatorPage(appState: widget.appState, boqState: widget.boqState);;
      case AppPage.organizationsList:
        return OrganizationsListPage(appState: widget.appState);
      case AppPage.materialCategory:
        return ManageMaterialCategoriesPage(appState: widget.appState);
      case AppPage.inactiveMaterialItems:
        return InactiveMaterialItemsPage(appState: widget.appState);
    }
  }

  /// Rebuilds the whole shell whenever AppState notifies — this is what
  /// makes the sidebar logo/name update after the organization loads or
  /// the logo is changed.
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) => _buildShell(context),
    );
  }

  Widget _buildShell(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    // logout() sets currentUser = null and notifies before the parent
    // swaps to the login screen — guard instead of using `!` so this
    // frame doesn't crash.
    final user = widget.appState.currentUser;
    if (user == null) return const SizedBox.shrink();

    final org = widget.appState.currentOrganization;

    final sidebar = _Sidebar(
      activePage: page,
      onNav: (p) {
        _go(p);
        if (!isWide) Navigator.of(context).pop(); // close the drawer
      },
      userName: user.name,
      roleLabel: user.role.label,
      orgName: org?.name ?? 'CivilMind Pro',
      logoUrl: org?.logoUrl,
      onLogout: widget.appState.logout,
      onChangeLogo: _changeLogo,   // new

    );

    if (isWide) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sidebar,
            Expanded(
              child: SafeArea(left: false, child: _body()),
            ),
          ],
        ),
      );
    }

    // Narrow screens: sidebar becomes a Drawer, opened from the AppBar.
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: Text(_title),
      ),
      drawer: Drawer(
        backgroundColor: Colors.transparent,
        child: sidebar,
      ),
      body: SafeArea(child: _body()),
    );
  }


}

class _Sidebar extends StatelessWidget {
  final AppPage activePage;
  final void Function(AppPage) onNav;
  final String userName;
  final String roleLabel;
  final String orgName;
  final String? logoUrl;
  final VoidCallback onLogout;
  final VoidCallback onChangeLogo;

  const _Sidebar({
    required this.activePage,
    required this.onNav,
    required this.userName,
    required this.roleLabel,
    required this.orgName,
    required this.logoUrl,
    required this.onLogout,
    required this.onChangeLogo,
  });

  bool get _hasLogo => logoUrl != null && logoUrl!.isNotEmpty;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      color: AppColors.navy,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header: org logo + name ──
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0x14FFFFFF))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: onChangeLogo,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipOval(
                              child: Container(
                                width: 36,
                                height: 36,
                                color: AppColors.navyDark,
                                child: _hasLogo
                                    ? Image.network(
                                  logoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, error, __) {
                                    debugPrint('Logo load failed for "$logoUrl": $error');
                                    return const Icon(Icons.apartment, color: Colors.white, size: 18);
                                  },
                                )
                                    : const Icon(Icons.apartment, color: Colors.white, size: 18),
                              ),
                            ),
                            Positioned(
                              right: -3,
                              bottom: -3,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                                child: const Icon(Icons.edit, size: 9, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          orgName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('v1.0 · Phase 1',
                      style: TextStyle(color: Color(0xFF8CA3BC), fontSize: 11, fontFamily: 'monospace')),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 4, bottom: 12),
                children: [
                  // ── Overview ──
                  _sectionLabel('OVERVIEW'),
                  _navItem(Icons.space_dashboard_outlined, 'Dashboard', AppPage.dashboard),
                  _navItem(Icons.folder_outlined, 'Projects', AppPage.projects),
                  _navItem(Icons.construction_outlined, 'Machinery Database', AppPage.machineryDatabase),

                  // ── Estimating ──
                  _sectionLabel('ESTIMATING'),
                  _navItem(Icons.calculate_outlined, 'Cost Calculator', AppPage.costCalculator),
                  //_navItem(Icons.note_add_outlined, 'BOQ Generator', AppPage.boqGenerator),
                  _navItem(Icons.visibility_outlined, 'BOQ Viewer', AppPage.boqViewer),
                  _navItem(Icons.functions, 'Formula Library', AppPage.formulaLibrary),

                  // ── Site operations ──
                  _sectionLabel('SITE OPERATIONS'),
                  _navItem(Icons.account_balance_wallet_outlined, 'Budget Tracker', AppPage.budgetTracker),
                  _navItem(Icons.engineering_outlined, 'Labour Ledger', AppPage.labourLedger),
                  _navItem(Icons.report_problem_outlined, 'Defect Logger', AppPage.defectLogger),

                  // ── Compliance ──
                  _sectionLabel('COMPLIANCE'),
                  _navItem(Icons.shield_outlined, 'Compliance Dashboard', AppPage.complianceDashboard),
                  _navItem(Icons.category_outlined, 'Project Classification', AppPage.projectClassification),
                  _navItem(Icons.account_tree_outlined, 'Lifecycle Gates', AppPage.lifecycleGates),
                  _navItem(Icons.fact_check_outlined, 'Inspection Lots', AppPage.inspectionLots),
                  _navItem(Icons.report_gmailerrorred_outlined, 'STOP / NCR / RFI / Change',
                      AppPage.stopNcrRfiChange),
                  _navItem(Icons.assignment_outlined, 'Statutory Forms', AppPage.statutoryForms),
                  _navItem(Icons.folder_special_outlined, 'Evidence Vault', AppPage.evidenceVault),
                  _navItem(Icons.gavel_outlined, 'Legal Sources & Standards',
                      AppPage.legalSourcesStandards),
                //  _navItem(Icons.storage_outlined, 'Audit & Backend', AppPage.auditBackend),

                  // ── Master data ──
                  _sectionLabel('MASTER DATA'),
                  _navItem(Icons.currency_rupee, 'Rate Master', AppPage.rateMaster),
                  _navItem(Icons.price_change_outlined, 'Rate Card', AppPage.rateCard),
                  _navItem(Icons.layers_outlined, 'Material Category', AppPage.materialCategory),
                  _navItem(Icons.inventory_2_outlined, 'Inactive Material Items', AppPage.inactiveMaterialItems),

                  // ── Administration ──
                  _sectionLabel('ADMINISTRATION'),
                  _navItem(Icons.business_outlined, 'Organizations', AppPage.organizationsList),
                  _navItem(Icons.people_outline, 'Users', AppPage.users),

                  // // ── Reference ──
                  // _sectionLabel('REFERENCE'),
                  // _navItem(Icons.checklist_outlined, 'SOP Checklists', AppPage.sopChecklists),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0x14FFFFFF))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                    child: Text(_initials(userName),
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(userName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        Text(roleLabel,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF8CA3BC), fontSize: 11)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: onLogout,
                    child: const Text('Log out',
                        style: TextStyle(color: Color(0xFF8CA3BC), fontSize: 11, decoration: TextDecoration.underline)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
    child: Text(text,
        style: const TextStyle(
            color: Color(0xFF6E88A3), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
  );

  Widget _navItem(IconData icon, String label, AppPage target) {
    final active = activePage == target;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Material(
        color: active ? AppColors.accentDark : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onNav(target),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(icon, size: 17, color: active ? Colors.white : const Color(0xFF9FB4CB)),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? Colors.white : const Color(0xFFC7D6E5),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      )),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}