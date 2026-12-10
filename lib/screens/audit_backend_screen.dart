import 'package:flutter/material.dart';
import 'compliance_state.dart';
import 'compliance_ui.dart';

class AuditBackendScreen extends StatelessWidget {
  final ComplianceState state;
  const AuditBackendScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return CmPage(
          state: state,
          title: 'Audit & Backend Enforcement',
          children: [
            CmSplit(
              sideWidth: 340,
              main: CmCard(
                title: 'Append-Only Audit Demonstration',
                trailing: CmGhostButton('Verify Hash Chain', onPressed: () {
                  final bad = state.verifyHashChain();
                  cmToast(
                    context,
                    bad == null
                        ? 'Hash chain intact across ${state.audit.length} event(s).'
                        : 'Chain broken at sequence $bad.',
                    error: bad != null,
                  );
                }),
                child: state.audit.isEmpty
                    ? const CmEmpty(title: 'No audit events yet.')
                    : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: state.audit.reversed
                      .map((e) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(color: CmColors.border),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CmBadge('#${e.seq}', tone: CmTone.neutral),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(e.action,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'monospace',
                                      color: CmColors.text)),
                            ),
                            Flexible(
                              child: Text('${e.at}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                      fontSize: 9.5, color: CmColors.muted)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(e.detail,
                            style: const TextStyle(
                                fontSize: 11,
                                color: CmColors.text,
                                height: 1.4)),
                        const SizedBox(height: 3),
                        Text(e.actor,
                            style: const TextStyle(
                                fontSize: 10, color: CmColors.muted)),
                        const SizedBox(height: 5),
                        SelectableText(
                          'sha256:${e.hash}',
                          style: const TextStyle(
                              fontSize: 9,
                              fontFamily: 'monospace',
                              color: CmColors.muted),
                        ),
                      ],
                    ),
                  ))
                      .toList(),
                ),
              ),
              side: const _BackendPanel(),
            ),
          ],
        );
      },
    );
  }
}

class _BackendPanel extends StatelessWidget {
  const _BackendPanel();

  static const _rules = [
    [
      'POST /gate/:id/approve',
      'must check authenticated project appointment, current required gate, verified legal '
          'source set, required forms, evidence object IDs/hashes, repeatable lot releases and '
          'open blocking controls.'
    ],
    [
      'POST /lot/:id/release',
      'must reject unauthorized users, superseded drawings, missing evidence, open '
          'STOP/NCR/RFI and invalid professional registration.'
    ],
    ['POST /change', 'must invalidate affected approvals server-side.'],
    [
      'POST /occupancy/release',
      'must remain disabled until the applicable completion / occupancy approval is server '
          'verified.'
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return CmCard(
      title: 'Production Backend Enforcement',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CmColors.navy,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Minimum server rules',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 10),
                ..._rules.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                          fontSize: 10.5, color: Color(0xFFD5E2EF), height: 1.5),
                      children: [
                        TextSpan(
                          text: '${r[0]} ',
                          style: const TextStyle(
                              fontFamily: 'monospace',
                              color: Color(0xFF8FD3FF),
                              fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: r[1]),
                      ],
                    ),
                  ),
                )),
                const SizedBox(height: 4),
                const Text('Suggested failures:',
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 6),
                const Text(
                  '403 ROLE_NOT_AUTHORIZED, 409 PRIOR_GATE_OPEN, 409 SOURCE_SET_UNVERIFIED, '
                      '409 BLOCKING_CONTROL_OPEN, 409 DRAWING_SUPERSEDED, 422 EVIDENCE_MISSING.',
                  style: TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      color: Color(0xFF9FD6B4),
                      height: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Important: the SHA-256 chain in this build detects ordinary record changes only '
                'inside this prototype. It is not a substitute for server-side immutable storage '
                'or cryptographic signing.',
            style: TextStyle(fontSize: 10.5, color: CmColors.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}