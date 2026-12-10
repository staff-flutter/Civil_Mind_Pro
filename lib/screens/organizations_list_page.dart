import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/organization.dart';
import '../theme/app_theme.dart';
import 'organization_detail_page.dart';

class OrganizationsListPage extends StatefulWidget {
  final AppState appState;
  const OrganizationsListPage({super.key, required this.appState});

  @override
  State<OrganizationsListPage> createState() => _OrganizationsListPageState();
}

class _OrganizationsListPageState extends State<OrganizationsListPage> {
  @override
  void initState() {
    super.initState();
    widget.appState.fetchOrganizations();
  }

  AppState get appState => widget.appState;

  Future<void> _refresh() => appState.fetchOrganizations();

  Future<void> _openDetail(Organization org) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrganizationDetailPage(appState: appState, organizationId: org.id),
      ),
    );
    // Refresh the list in case the org was edited or deleted while
    // viewing the detail page.
    if (mounted) appState.fetchOrganizations();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final orgs = appState.organizations;
          return RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Organizations',
                                    style: TextStyle(fontSize: 20,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(
                                  "${orgs.length} organization${orgs.length == 1
                                      ? ''
                                      : 's'}",
                                  style: const TextStyle(
                                      color: AppColors.textMuted, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Refresh',
                            onPressed: appState.isLoadingOrganizations
                                ? null
                                : () => appState.fetchOrganizations(),
                            icon: const Icon(Icons.refresh, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      if (appState.organizationsError != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDECEC),
                            border: Border.all(color: const Color(0xFFF3B7B7)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, size: 18,
                                  color: Color(0xFFB3261E)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appState.organizationsError!,
                                  style: const TextStyle(
                                      color: Color(0xFFB3261E), fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),

                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: appState.isLoadingOrganizations && orgs.isEmpty
                            ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                            : orgs.isEmpty
                            ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text('No organizations found.',
                                style: TextStyle(color: AppColors.textMuted)),
                          ),
                        )
                            : Column(
                          children: [
                            for (int i = 0; i < orgs.length; i++)
                              _orgRow(orgs[i], isLast: i == orgs.length - 1),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ));
        }
    );
  }

  Widget _orgRow(Organization org, {required bool isLast}) {
    return InkWell(
      onTap: () => _openDetail(org),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          border: isLast ? null : const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(org.name.isEmpty ? '(unnamed organization)' : org.name,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  if (org.contactEmail != null && org.contactEmail!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(org.contactEmail!,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}