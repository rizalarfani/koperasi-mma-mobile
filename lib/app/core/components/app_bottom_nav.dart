import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../routes/app_pages.dart';
import '../theme/app_colors.dart';

/// Bottom navigation utama (Beranda, Simpan, Pinjam, Transaksi, Profil).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex});

  final int currentIndex;

  static const _items = [
    ('Beranda', 'assets/icons/nav_home.svg', AppRoutes.home),
    ('Simpan', 'assets/icons/nav_simpan.svg', AppRoutes.simpanan),
    ('Pinjam', 'assets/icons/nav_pinjam.svg', AppRoutes.loanList),
    ('Transaksi', 'assets/icons/nav_transaksi.svg', AppRoutes.transaksi),
    ('Profil', 'assets/icons/nav_profil.svg', AppRoutes.profile),
  ];

  void _onTap(int index) {
    final route = _items[index].$3;
    if (index == currentIndex) return;
    Get.offAllNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => _onTap(i),
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        if (currentIndex == i)
                          Container(
                            width: 32,
                            height: 2,
                            color: AppColors.primary,
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Column(
                            children: [
                              SizedBox(
                                width: 26,
                                height: 24,
                                child: Center(
                                  child: SvgPicture.asset(
                                    _items[i].$2,
                                    colorFilter: ColorFilter.mode(
                                      currentIndex == i
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Mengecil (bukan terpotong) di layar sempit.
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _items[i].$1,
                                  maxLines: 1,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    height: 1,
                                    color: currentIndex == i
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
