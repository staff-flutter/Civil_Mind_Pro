import 'package:flutter/material.dart';
import 'compliance_state.dart';
import 'compliance_ui.dart';

class ComplianceDashboardScreen extends StatelessWidget {
  final ComplianceState state;

  /// Lets the dashboard buttons jump to other compliance pages.
  final VoidCallback? onOpenGates;
  final VoidCallback? onOpenControls;

  const ComplianceDashboardScreen({
    super.key,
    required this.state,
    this.onOpenGates,
    this.onOpenControls,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final gate = state.currentRequiredGate;
        return CmPage(
          state: state,
          title: 'Project Compliance Dashboard',
          children: [
            _StatStrip(state: state),
            const SizedBox(height: 16),
            CmSplit(
              main: CmCard(
                title: 'Compliance Readiness',
                trailing: onOpenGates == null
                    ? null
                    : CmPrimaryButton('Open Lifecycle Gates', onPressed: onOpenGates),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!state.sourceSetVerified)
                      const CmBanner(
                        title: 'HARD STOP — legal source set not verified',
                        message:
                        'Gate approvals require the controlled legal/source register to be '
                            'verified. Changing the source set invalidates prior approvals for '
                            're-review.',
                        tone: CmTone.warn,
                      )
                    else if (state.reReviewCount > 0)
                      CmBanner(
                        title: 'RE-REVIEW REQUIRED',
                        message:
                        '${state.reReviewCount} approved gate(s) were invalidated by a later '
                            'change and must be re-signed.',
                        tone: CmTone.warn,
                      )
                    else
                      const CmBanner(
                        title: 'Source set verified',
                        message:
                        'Sequential gate approvals are released. Every approval still '
                            'requires evidence, accepted forms and an authorised signatory.',
                        tone: CmTone.ok,
                      ),
                    const SizedBox(height: 14),
                    _ReadinessStrip(state: state),
                    const SizedBox(height: 14),
                    const Text(
                      'Release logic: project classification → professional appointments → design '
                          'release → structural/fire/MEP release → permit → commencement → repeatable '
                          'foundation / structural inspection lots → plinth and last-storey statutory '
                          'holds → testing → completion / occupancy → handover.',
                      style: TextStyle(fontSize: 10.5, color: CmColors.muted, height: 1.5),
                    ),
                  ],
                ),
              ),
              side: CmCard(
                title: 'Current Required Gate',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (gate == null)
                      const CmEmpty(
                        title: 'All applicable gates approved',
                        subtitle: 'Handover record is ready for archive.',
                      )
                    else ...[
                      CmBadge(gate.code, tone: CmTone.danger),
                      const SizedBox(height: 8),
                      Text(gate.title,
                          style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: CmColors.text)),
                      const SizedBox(height: 6),
                      Text(gate.description,
                          style: const TextStyle(
                              fontSize: 11, color: CmColors.muted, height: 1.45)),
                      const SizedBox(height: 14),
                      ...state.blockReasonsFor(gate).take(4).map(
                            (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('· ',
                                  style: TextStyle(color: CmColors.dangerFg)),
                              Expanded(
                                child: Text(r,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: CmColors.dangerFg,
                                        height: 1.4)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (onOpenControls != null)
                        CmGhostButton('Review Open Controls', onPressed: onOpenControls),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatStrip extends StatelessWidget {
  final ComplianceState state;
  const _StatStrip({required this.state});

  @override
  Widget build(BuildContext context) {
    final stats = <_Stat>[
      _Stat('LIFECYCLE GATES', '${state.approvedGateCount}/${state.totalGateCount}',
          'Sequential hard stops active'),
      _Stat('LEGAL SOURCE SET', state.sourceSetLabel, 'Verification required before approvals',
          big: false, tone: state.sourceSetVerified ? CmTone.ok : CmTone.danger),
      _Stat('OPEN CONTROLS', '${state.openControls.length}',
          state.openControls.isEmpty ? 'No open controls' : 'Blocking review required'),
      _Stat('INSPECTION LOTS', '${state.releasedLotCount}/${state.lots.length}',
          'Released / total'),
      _Stat('STATUTORY FORMS', '${state.resolvedFormCount}/${state.forms.length}',
          'Complete or professionally N/A'),
      _Stat('EVIDENCE OBJECTS', '${state.evidence.length}', 'SHA-256 metadata records'),
    ];

    return LayoutBuilder(builder: (context, c) {
      final columns = c.maxWidth > 1080
          ? 6
          : c.maxWidth > 820
          ? 3
          : c.maxWidth > 520
          ? 2
          : 1;
      const gap = 12.0;
      final width = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: stats.map((s) => SizedBox(width: width, child: s)).toList(),
      );
    });
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final bool big;
  final CmTone tone;

  const _Stat(this.label, this.value, this.caption,
      {this.big = true, this.tone = CmTone.neutral});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CmColors.card,
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: CmColors.muted)),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: big ? 24 : 19,
              fontWeight: FontWeight.bold,
              color: tone == CmTone.danger ? CmColors.dangerFg : CmColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(caption,
              style: const TextStyle(fontSize: 10, color: CmColors.muted, height: 1.35)),
        ],
      ),
    );
  }
}

class _ReadinessStrip extends StatelessWidget {
  final ComplianceState state;
  const _ReadinessStrip({required this.state});

  @override
  Widget build(BuildContext context) {
    final items = <List<String>>[
      ['${(state.gateCompletion * 100).round()}%', 'GATE COMPLETION'],
      ['${state.openStopWork}', 'OPEN STOP-WORK'],
      ['${state.reReviewCount}', 'RE-REVIEW GATES'],
      [
        '${state.project.coreFieldsFilled}/${ProjectRecord.coreFieldCount}',
        'CORE PROJECT FIELDS'
      ],
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: CmColors.navy,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        runSpacing: 16,
        spacing: 16,
        children: items
            .map((i) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(i[0],
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    color: Colors.white)),
            const SizedBox(height: 6),
            Text(i[1],
                style: const TextStyle(
                    fontSize: 9.5,
                    letterSpacing: 0.7,
                    color: Color(0xFFA8BDD3))),
          ],
        ))
            .toList(),
      ),
    );
  }
}