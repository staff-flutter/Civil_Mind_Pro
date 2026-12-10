import 'package:flutter/material.dart';
import '../boq/boq_models.dart';
import '../theme/app_theme.dart';

Widget boqSectionCard({required Widget child}) => Container(
  padding: const EdgeInsets.all(20),
  margin: const EdgeInsets.only(bottom: 16),
  decoration: BoxDecoration(
    color: AppColors.card,
    border: Border.all(color: AppColors.border),
    borderRadius: BorderRadius.circular(10),
  ),
  child: child,
);

/// Renders one category's line-item table. Used by both the Generator's
/// review step (numbered: false, "QTY"/"IS REF") and the Viewer
/// (numbered: true, "QUANTITY"/"IS CODE") to match the two slightly
/// different header labels seen in the source screenshots.
Widget boqResultTable(BoqCategoryResult result, {required bool numbered}) {
  return boqSectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                result.categoryName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(6)),
              child: Text(result.isCode, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
            ),
            const SizedBox(width: 8),
            Text(
              '₹${result.subtotal.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 560),
            child: Table(
              columnWidths: numbered ? const {0: FixedColumnWidth(28)} : const {},
              children: [
                TableRow(children: [
                  if (numbered) _th('#'),
                  _th('DESCRIPTION'),
                  _th('UNIT'),
                  _th(numbered ? 'QUANTITY' : 'QTY'),
                  _th('RATE (₹)'),
                  _th('AMOUNT (₹)'),
                  _th(numbered ? 'IS CODE' : 'IS REF'),
                ]),
                for (int i = 0; i < result.items.length; i++)
                  TableRow(children: [
                    if (numbered) _td('${i + 1}'),
                    _td(result.items[i].description),
                    _td(result.items[i].unit),
                    _td(result.items[i].qty == null ? '-' : result.items[i].qty!.toStringAsFixed(2)),
                    _td(result.items[i].rate == null ? '-' : result.items[i].rate!.toStringAsFixed(0)),
                    _td('₹${result.items[i].amount.toStringAsFixed(0)}'),
                    _td(result.items[i].isRef),
                  ]),
              ],
            ),
          ),
        ),
        const Divider(height: 20, color: AppColors.border),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Text('Subtotal', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            const SizedBox(width: 20),
            Text('₹${result.subtotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    ),
  );
}

Widget _th(String text) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
  child: Text(text, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
);

Widget _td(String text) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
  child: Text(text, style: const TextStyle(fontSize: 12.5)),
);
