import 'package:flutter/material.dart';
import 'compliance_state.dart';

/// Palette used by the compliance module. Kept local so the module does not
/// depend on names that may not exist in AppColors.
class CmColors {
  static const canvas = Color(0xFFF4F6F9);
  static const card = Colors.white;
  static const border = Color(0xFFDDE3EB);
  static const text = Color(0xFF1B2733);
  static const muted = Color(0xFF6B7A8C);
  static const teal = Color(0xFF17786F);
  static const navy = Color(0xFF15304A);

  static const dangerBg = Color(0xFFFDECEC);
  static const dangerFg = Color(0xFFB3261E);
  static const warnBg = Color(0xFFFFF4E0);
  static const warnFg = Color(0xFF9A6100);
  static const okBg = Color(0xFFE6F4EA);
  static const okFg = Color(0xFF1E7B34);
  static const infoBg = Color(0xFFE8F0FA);
  static const infoFg = Color(0xFF1A4E8A);
  static const neutralBg = Color(0xFFEFF1F4);
}

/// Below this width the module stacks instead of sitting side by side.
const double kCmNarrow = 720;


const double kCmFieldRadius = 8;

OutlineInputBorder cmBorder(Color color, {double width = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(kCmFieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );

enum CmTone { neutral, info, ok, warn, danger }

extension _ToneColors on CmTone {
  Color get bg => switch (this) {
    CmTone.neutral => CmColors.neutralBg,
    CmTone.info => CmColors.infoBg,
    CmTone.ok => CmColors.okBg,
    CmTone.warn => CmColors.warnBg,
    CmTone.danger => CmColors.dangerBg,
  };

  Color get fg => switch (this) {
    CmTone.neutral => CmColors.muted,
    CmTone.info => CmColors.infoFg,
    CmTone.ok => CmColors.okFg,
    CmTone.warn => CmColors.warnFg,
    CmTone.danger => CmColors.dangerFg,
  };
}

/// Standard page scaffold: breadcrumb + title bar, prototype-boundary banner,
/// then the page content in a scroll view.
class CmPage extends StatelessWidget {
  final ComplianceState state;
  final String title;
  final List<Widget> children;
  final bool showBoundary;
  final List<Widget> actions;
  final bool showExport;

  const CmPage({
    super.key,
    required this.state,
    required this.title,
    required this.children,
    this.showBoundary = true,
    this.actions = const [],
    this.showExport = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CmColors.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TitleBar(state: state, title: title, actions: actions, showExport: showExport),
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showBoundary) const _BoundaryBanner(),
                  if (showBoundary) const SizedBox(height: 16),
                  ...children,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleBar extends StatelessWidget {
  final ComplianceState state;
  final String title;
  final List<Widget> actions;
  final bool showExport;

  const _TitleBar({required this.state, required this.title, required this.actions,required this.showExport,});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: CmColors.border)),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CivilMind Pro · ${state.project.name.isEmpty ? 'New Project' : state.project.name}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: CmColors.muted),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, color: CmColors.text),
            ),
          ],
        );

        final exportButton = OutlinedButton(
          onPressed: () => _showExport(context, state),
          style: OutlinedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            side: const BorderSide(color: CmColors.border),
            foregroundColor: CmColors.text,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: const Text('Export Audit JSON',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12)),
        );

        // Narrow layout
        if (c.maxWidth < kCmNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              if (showExport) ...[
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerLeft, child: exportButton),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: actions),
              ],
            ],
          );
        }

        // Wide layout (Session picker removed entirely)
        return Row(
          children: [
            Flexible(child: heading),
            const SizedBox(width: 16),
            ...actions.expand((a) => [a, const SizedBox(width: 8)]),
            if (showExport) exportButton,
          ],
        );
      }),
    );
  }

  static void _showExport(BuildContext context, ComplianceState state) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Audit export'),
        content: SizedBox(
          width: 620,
          height: 420,
          child: SingleChildScrollView(
            child: SelectableText(
              state.exportAuditJson(),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }
}
class _SessionPicker extends StatelessWidget {
  final ComplianceState state;
  const _SessionPicker({required this.state});

  static const _roles = <String, String>{
    'Demo Administrator · Admin': 'Admin',
    'R. Anand · Registered Architect / Engineer': 'Registered Architect / Engineer',
    'S. Meera · Registered Structural Engineer': 'Registered Structural Engineer',
    'K. Prasad · Registered Construction Engineer': 'Registered Construction Engineer',
    'V. Ilango · Quality Auditor': 'Quality Auditor',
    'N. Fathima · Fire & Life Safety Consultant': 'Fire & Life Safety Consultant',
    'T. Gopal · MEP Lead': 'MEP Lead',
  };

  @override
  Widget build(BuildContext context) {
    final current = '${state.signatoryName} · ${state.signatoryRole}';
    final value = _roles.containsKey(current) ? current : _roles.keys.first;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(4),
        color: Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          isExpanded: true, // keeps long role names inside the box
          style: const TextStyle(fontSize: 12, color: CmColors.text),
          selectedItemBuilder: (context) => _roles.keys
              .map((k) => Align(
            alignment: Alignment.centerLeft,
            child: Text(k,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: CmColors.text)),
          ))
              .toList(),
          items: _roles.keys
              .map((k) => DropdownMenuItem(
            value: k,
            child: Text(k, overflow: TextOverflow.ellipsis),
          ))
              .toList(),
          onChanged: (v) {
            if (v == null) return;
            state.setSignatory(v.split(' · ').first, _roles[v]!, 'INTERNAL-DEMO');
          },
        ),
      ),
    );
  }
}

class _BoundaryBanner extends StatelessWidget {
  const _BoundaryBanner();

  @override
  Widget build(BuildContext context) {
    // The constant already opens with "Prototype boundary: " — strip it so the
    // bold label below isn't printed twice.
    const prefix = 'Prototype boundary: ';
    final body = ComplianceState.prototypeBoundary.startsWith(prefix)
        ? ComplianceState.prototypeBoundary.substring(prefix.length)
        : ComplianceState.prototypeBoundary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CmColors.dangerBg,
        border: Border.all(color: const Color(0xFFF3C9C6)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF7A2A25), height: 1.45),
          children: [
            const TextSpan(
                text: prefix, style: TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(text: body),
          ],
        ),
      ),
    );
  }
}

/// White panel with an optional header row.
class CmCard extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  const CmCard({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CmColors.card,
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            LayoutBuilder(builder: (context, c) {
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title!,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: CmColors.text)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!,
                        style: const TextStyle(
                            fontSize: 11, color: CmColors.muted, height: 1.4)),
                  ],
                ],
              );

              if (trailing == null) return titleBlock;

              // Stack when there isn't room for a title and a control side by side.
              if (c.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    const SizedBox(height: 10),
                    Align(alignment: Alignment.centerLeft, child: trailing!),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: 12),
                  Flexible(child: trailing!),
                ],
              );
            }),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

class CmBadge extends StatelessWidget {
  final String text;
  final CmTone tone;
  const CmBadge(this.text, {super.key, this.tone = CmTone.neutral});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(3)),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.4, color: tone.fg),
      ),
    );
  }
}

class CmBanner extends StatelessWidget {
  final String? title;
  final String message;
  final CmTone tone;
  const CmBanner({super.key, this.title, required this.message, this.tone = CmTone.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.bold, color: tone.fg)),
            const SizedBox(height: 4),
          ],
          Text(message,
              style: TextStyle(fontSize: 11.5, color: tone.fg, height: 1.45)),
        ],
      ),
    );
  }
}

/// Uppercase-labelled text field used across the compliance forms.
class CmField extends StatefulWidget {
  final String label;
  final String initialValue;
  final String? helper;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const CmField({
    super.key,
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.helper,
    this.enabled = true,
  });

  @override
  State<CmField> createState() => _CmFieldState();
}

class _CmFieldState extends State<CmField> {
  late final TextEditingController _c = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label.toUpperCase(),
            style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: CmColors.muted)),
        const SizedBox(height: 5),
        TextField(
          controller: _c,
          enabled: widget.enabled,
          style: const TextStyle(fontSize: 13, color: CmColors.text),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: widget.enabled ? Colors.white : CmColors.neutralBg,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: cmBorder(CmColors.border),
            enabledBorder: cmBorder(CmColors.border),
            disabledBorder: cmBorder(CmColors.border),
            focusedBorder: cmBorder(CmColors.teal, width: 1.5),
            errorBorder: cmBorder(CmColors.dangerFg),
            focusedErrorBorder: cmBorder(CmColors.dangerFg, width: 1.5),
          ),
          onChanged: widget.onChanged,
        ),
        if (widget.helper != null) ...[
          const SizedBox(height: 4),
          Text(widget.helper!,
              style: const TextStyle(fontSize: 10, color: CmColors.muted, height: 1.35)),
        ],
      ],
    );
  }
}

/// Uppercase-labelled dropdown.
class CmSelect<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final String? helper;

  const CmSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    this.helper,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: CmColors.muted)),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: CmColors.border),
            borderRadius: BorderRadius.circular(kCmFieldRadius),
            color: Colors.white,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              isDense: true,
              borderRadius: BorderRadius.circular(kCmFieldRadius), // rounds the open menu
              style: const TextStyle(fontSize: 13, color: CmColors.text),
              items: options
                  .map((o) => DropdownMenuItem(
                value: o,
                child: Text(labelOf(o), overflow: TextOverflow.ellipsis),
              ))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 4),
          Text(helper!,
              style: const TextStyle(fontSize: 10, color: CmColors.muted, height: 1.35)),
        ],
      ],
    );
  }
}

/// Two-column form row that collapses to one column on narrow screens.
class CmRow extends StatelessWidget {
  final Widget left;
  final Widget? right;
  const CmRow({super.key, required this.left, this.right});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 520 || right == null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            left,
            if (right != null) ...[const SizedBox(height: 14), right!],
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          const SizedBox(width: 18),
          Expanded(child: right!),
        ],
      );
    });
  }
}

/// Main content + side rail, stacking on narrow screens.
class CmSplit extends StatelessWidget {
  final Widget main;
  final Widget side;
  final double sideWidth;
  const CmSplit({super.key, required this.main, required this.side, this.sideWidth = 300});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 820) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [main, const SizedBox(height: 16), side],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: main),
          const SizedBox(width: 16),
          SizedBox(width: sideWidth, child: side),
        ],
      );
    });
  }
}

class CmEmpty extends StatelessWidget {
  final String title;
  final String? subtitle;
  const CmEmpty({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 46, horizontal: 16),
      child: Column(
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: CmColors.text)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, color: CmColors.muted)),
          ],
        ],
      ),
    );
  }
}

/// Small label/value row used in the side rails.
class CmKeyValue extends StatelessWidget {
  final String label;
  final String value;
  final CmTone? valueTone;
  final bool bold;

  const CmKeyValue(this.label, this.value, {super.key, this.valueTone, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(fontSize: 11.5, color: CmColors.muted)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                color: valueTone?.fg ?? CmColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CmPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  const CmPrimaryButton(this.label, {super.key, this.onPressed, this.color = CmColors.teal});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFB8C6D2),
        disabledForegroundColor: Colors.white,
        elevation: 0,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }
}

class CmGhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const CmGhostButton(this.label, {super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: CmColors.border),
        foregroundColor: CmColors.text,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5)),
    );
  }
}

void cmToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message, style: const TextStyle(fontSize: 12.5)),
      backgroundColor: error ? CmColors.dangerFg : CmColors.navy,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}