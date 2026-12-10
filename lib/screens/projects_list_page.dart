import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/project_record.dart';
import 'project_detail_page.dart';

class ProjectsListPage extends StatefulWidget {
  final AppState appState;
  const ProjectsListPage({super.key, required this.appState});

  @override
  State<ProjectsListPage> createState() => _ProjectsListPageState();
}

class _ProjectsListPageState extends State<ProjectsListPage> {
  @override
  void initState() {
    super.initState();
    widget.appState.fetchProjects();
  }

  AppState get appState => widget.appState;

  Future<void> _openDetail(ProjectRecord project) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProjectDetailPage(appState: appState, projectId: project.id),
      ),
    );
    if (mounted) appState.fetchProjects();
  }

  @override
  Widget build(BuildContext context) {
    final projects = appState.apiProjects;
    return SingleChildScrollView(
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
                      const Text('Projects', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        "${projects.length} project${projects.length == 1 ? '' : 's'}",
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: appState.isLoadingProjects ? null : () => appState.fetchProjects(),
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (appState.projectsError != null)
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
                    const Icon(Icons.error_outline, size: 18, color: Color(0xFFB3261E)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        appState.projectsError!,
                        style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13),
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
              child: appState.isLoadingProjects && projects.isEmpty
                  ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
                  : projects.isEmpty
                  ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text('No projects found.', style: TextStyle(color: AppColors.textMuted)),
                ),
              )
                  : Column(
                children: [
                  for (int i = 0; i < projects.length; i++)
                    _projectRow(projects[i], isLast: i == projects.length - 1),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _projectRow(ProjectRecord project, {required bool isLast}) {
    return InkWell(
      onTap: () => _openDetail(project),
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
                  Text(project.projectName.isEmpty ? '(unnamed project)' : project.projectName,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 3),
                  Text('${project.clientName} · ${project.siteAddress}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accentTint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(project.status,
                  style: const TextStyle(color: AppColors.accentDark, fontSize: 11.5, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}