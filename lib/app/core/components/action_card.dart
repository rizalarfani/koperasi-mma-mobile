import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/text_styles.dart';

/// Satu kotak di [ActionCard]: ikon di petak krem, label di bawahnya.
class ActionCardItem {
  const ActionCardItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;

  /// Ikon (mis. `Icon` atau `SvgPicture`); disembunyikan dari pembaca layar
  /// karena [label] sudah menjelaskannya.
  final Widget icon;
  final VoidCallback onTap;
}

/// Kartu aksi putih yang menjorok dari header marun (tab Simpan dan Pinjam):
/// kotak-kotak sama lebar, dipisah garis tipis, dengan bayangan marun lembut
/// seperti kartu saldo di Home.
class ActionCard extends StatelessWidget {
  const ActionCard({super.key, required this.items});

  final List<ActionCardItem> items;

  static const _radius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: _radius,
        boxShadow: [
          BoxShadow(
            color: Color(0x1F681727), // sama dengan kartu saldo di Home
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: _radius,
        // Tinggi mengikuti label terpanjang agar semua kotak sejajar.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, item) in items.indexed) ...[
                if (i > 0)
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    indent: 20,
                    endIndent: 20,
                    color: AppColors.listDivider,
                  ),
                Expanded(child: _ActionTile(item: item)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.item});

  final ActionCardItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 14),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.alertBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: ExcludeSemantics(child: item.icon),
              ),
              const SizedBox(height: 10),
              Text(
                item.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.poppinsCaption.copyWith(
                  color: AppColors.textDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
