import 'package:flutter/material.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_bottom_sheet.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_search_field.dart';
import 'package:pos_andro/core/widgets/app_section_header.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';

enum _PreviewTab { tampilan, komponen, interaksi }

/// Development-only interactive showcase of POS design tokens and components.
class DesignSystemPreviewScreen extends StatefulWidget {
  const DesignSystemPreviewScreen({super.key});

  @override
  State<DesignSystemPreviewScreen> createState() =>
      _DesignSystemPreviewScreenState();
}

class _DesignSystemPreviewScreenState extends State<DesignSystemPreviewScreen> {
  _PreviewTab _activeTab = _PreviewTab.tampilan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _PreviewHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s8,
                AppSpacing.s16,
                AppSpacing.s12,
              ),
              child: AppSegmentedControl<_PreviewTab>(
                selectedValue: _activeTab,
                onChanged: (tab) {
                  setState(() {
                    _activeTab = tab;
                  });
                },
                options: const [
                  AppSegmentOption(
                    value: _PreviewTab.tampilan,
                    label: 'Tampilan',
                  ),
                  AppSegmentOption(
                    value: _PreviewTab.komponen,
                    label: 'Komponen',
                  ),
                  AppSegmentOption(
                    value: _PreviewTab.interaksi,
                    label: 'Interaksi',
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: switch (_activeTab) {
                _PreviewTab.tampilan => const _TampilanTab(),
                _PreviewTab.komponen => const _KomponenTab(),
                _PreviewTab.interaksi => const _InteraksiTab(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewHeader extends StatelessWidget {
  const _PreviewHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s16,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      child: Row(
        children: [
          _PosLogoBadge(size: AppDimensions.iconContainerMedium),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('POS', style: AppTypography.sectionTitle),
                Text('Pratinjau Desain', style: AppTypography.caption),
              ],
            ),
          ),
          const AppBadge(
            label: 'Dev Only',
            variant: AppBadgeVariant.information,
            icon: Icons.palette_outlined,
          ),
        ],
      ),
    );
  }
}

class _PosLogoBadge extends StatelessWidget {
  const _PosLogoBadge({this.size = AppDimensions.iconContainerLarge});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.secondarySurface,
              borderRadius: BorderRadius.circular(AppRadius.iconContainer),
            ),
            child: Icon(
              Icons.point_of_sale_rounded,
              color: AppColors.primary,
              size: size * 0.48,
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: AppDimensions.statusDotSize,
              height: AppDimensions.statusDotSize,
              decoration: BoxDecoration(
                color: AppColors.turquoiseAccent,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TampilanTab extends StatefulWidget {
  const _TampilanTab();

  @override
  State<_TampilanTab> createState() => _TampilanTabState();
}

class _TampilanTabState extends State<_TampilanTab> {
  bool _rememberDevice = true;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s20,
        AppSpacing.s16,
        AppSpacing.s32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Column(
              children: [
                const _PosLogoBadge(size: AppDimensions.iconContainerLarge),
                const SizedBox(height: AppSpacing.s16),
                Text.rich(
                  TextSpan(
                    text: 'Selamat Datang di ',
                    style: AppTypography.pageTitle,
                    children: [
                      TextSpan(
                        text: 'POS',
                        style: AppTypography.pageTitle.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Antarmuka kasir offline yang bersih, cepat, dan mudah digunakan.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          AppCard(
            borderRadius: AppRadius.formCardRadius,
            showShadow: true,
            padding: const EdgeInsets.all(AppSpacing.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppTextField(
                  label: 'Email',
                  trailingLabel: 'Wajib',
                  hintText: 'contoh: kasir.demo@pos.local',
                  prefixIcon: Icons.person_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.s16),
                const AppTextField(
                  label: 'Kata Sandi',
                  trailingLabel: 'Demo UI',
                  hintText: 'Masukkan kata sandi contoh',
                  prefixIcon: Icons.lock_outline_rounded,
                  enablePasswordToggle: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.s12),
                InkWell(
                  onTap: () {
                    setState(() {
                      _rememberDevice = !_rememberDevice;
                    });
                  },
                  borderRadius: AppRadius.secondaryButtonRadius,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppDimensions.minTouchTarget,
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _rememberDevice,
                          onChanged: (value) {
                            setState(() {
                              _rememberDevice = value ?? false;
                            });
                          },
                        ),
                        const SizedBox(width: AppSpacing.s4),
                        Expanded(
                          child: Text(
                            'Ingat perangkat ini',
                            style: AppTypography.body,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                AppButton(
                  label: 'Masuk',
                  leadingIcon: Icons.login_rounded,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Pratinjau tampilan masuk — autentikasi belum diaktifkan.',
                      type: AppSnackbarType.information,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Contoh Aksi Sekunder',
                  variant: AppButtonVariant.secondary,
                  leadingIcon: Icons.auto_awesome_outlined,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Tombol demo sekunder berhasil ditekan.',
                      type: AppSnackbarType.success,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Container(
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: const BoxDecoration(
              color: AppColors.infoBackground,
              borderRadius: AppRadius.productCardRadius,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppDimensions.iconContainerSmall,
                  height: AppDimensions.iconContainerSmall,
                  decoration: BoxDecoration(
                    color: AppColors.turquoiseAccent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.offline_bolt_outlined,
                    color: AppColors.textPrimary,
                    size: AppDimensions.iconMedium,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Siap Beroperasi Offline',
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        'Banner informasi memakai latar #DEF7F9 dengan aksen #6DF5E1 dan kontras teks gelap.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.infoForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'Palet Warna Resmi',
            subtitle: 'Token warna terpusat dari AppColors',
          ),
          const SizedBox(height: AppSpacing.s12),
          const Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              _ColorSwatchChip(
                name: 'Primary',
                hex: '#4F46E5',
                color: AppColors.primary,
              ),
              _ColorSwatchChip(
                name: 'Primary Dark',
                hex: '#3525CD',
                color: AppColors.primaryDark,
              ),
              _ColorSwatchChip(
                name: 'Background',
                hex: '#FAF8FF',
                color: AppColors.background,
              ),
              _ColorSwatchChip(
                name: 'Surface',
                hex: '#FFFFFF',
                color: AppColors.surface,
              ),
              _ColorSwatchChip(
                name: 'Input Bg',
                hex: '#F2F3FF',
                color: AppColors.inputBackground,
              ),
              _ColorSwatchChip(
                name: 'Secondary',
                hex: '#EAEDFF',
                color: AppColors.secondarySurface,
              ),
              _ColorSwatchChip(
                name: 'Info Bg',
                hex: '#DEF7F9',
                color: AppColors.infoBackground,
              ),
              _ColorSwatchChip(
                name: 'Turquoise',
                hex: '#6DF5E1',
                color: AppColors.turquoiseAccent,
              ),
              _ColorSwatchChip(
                name: 'Text Primary',
                hex: '#151A30',
                color: AppColors.textPrimary,
              ),
              _ColorSwatchChip(
                name: 'Text Secondary',
                hex: '#6B7280',
                color: AppColors.textSecondary,
              ),
              _ColorSwatchChip(
                name: 'Success',
                hex: '#059669',
                color: AppColors.success,
              ),
              _ColorSwatchChip(
                name: 'Warning',
                hex: '#D97706',
                color: AppColors.warning,
              ),
              _ColorSwatchChip(
                name: 'Error',
                hex: '#DC2626',
                color: AppColors.error,
              ),
              _ColorSwatchChip(
                name: 'Border',
                hex: '#E5E7F2',
                color: AppColors.border,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'Skala Tipografi',
            subtitle: 'Plus Jakarta Sans (400, 500, 600, 700)',
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Display 28 Bold', style: AppTypography.display),
                const SizedBox(height: AppSpacing.s8),
                Text('Page Title 24 Bold', style: AppTypography.pageTitle),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Section Title 18 SemiBold',
                  style: AppTypography.sectionTitle,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text('Card Title 16 SemiBold', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Body 14 Regular — Teks standar yang mudah dibaca pada perangkat kasir.',
                  style: AppTypography.body,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text('Button 15 SemiBold', style: AppTypography.button),
                const SizedBox(height: AppSpacing.s8),
                Text('Caption 12 Medium', style: AppTypography.caption),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Product Price 16 Bold — Rp3.500',
                  style: AppTypography.productPrice,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Payment Total 26 Bold — Rp125.000',
                  style: AppTypography.paymentTotal,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'Contoh Lencana Status',
            subtitle: 'Ikon dan teks eksplisit tanpa mengandalkan warna saja',
          ),
          const SizedBox(height: AppSpacing.s12),
          const _StatusBadgeGroup(),
        ],
      ),
    );
  }
}

class _ColorSwatchChip extends StatelessWidget {
  const _ColorSwatchChip({
    required this.name,
    required this.hex,
    required this.color,
  });

  final String name;
  final String hex;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.secondaryButtonRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(hex, style: AppTypography.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadgeGroup extends StatelessWidget {
  const _StatusBadgeGroup();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        AppBadge(
          label: 'Aman',
          variant: AppBadgeVariant.success,
          icon: Icons.check_circle_outline_rounded,
        ),
        AppBadge(
          label: 'Menipis',
          variant: AppBadgeVariant.warning,
          icon: Icons.warning_amber_rounded,
        ),
        AppBadge(
          label: 'Habis',
          variant: AppBadgeVariant.error,
          icon: Icons.cancel_outlined,
        ),
        AppBadge(
          label: 'Selesai',
          variant: AppBadgeVariant.success,
          icon: Icons.task_alt_rounded,
        ),
        AppBadge(
          label: 'Dibatalkan',
          variant: AppBadgeVariant.error,
          icon: Icons.block_rounded,
        ),
        AppBadge(
          label: 'Aktif',
          variant: AppBadgeVariant.information,
          icon: Icons.verified_outlined,
        ),
        AppBadge(
          label: 'Nonaktif',
          variant: AppBadgeVariant.neutral,
          icon: Icons.pause_circle_outline_rounded,
        ),
      ],
    );
  }
}

class _KomponenTab extends StatefulWidget {
  const _KomponenTab();

  @override
  State<_KomponenTab> createState() => _KomponenTabState();
}

class _KomponenTabState extends State<_KomponenTab> {
  final GlobalKey<FormState> _validationFormKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _validatedInputController =
      TextEditingController();

  String _searchQuery = '';
  String _segmentValue = 'semua';
  int _cardTapCount = 0;

  @override
  void dispose() {
    _searchController.dispose();
    _validatedInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s20,
        AppSpacing.s16,
        AppSpacing.s32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            title: 'Tombol Aksi',
            subtitle: 'Varian, state nonaktif, dan state loading stabil',
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppButton(
                  label: 'Tombol Primer',
                  leadingIcon: Icons.check_rounded,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Tombol primer ditekan.',
                      type: AppSnackbarType.information,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Tombol Sekunder',
                  variant: AppButtonVariant.secondary,
                  leadingIcon: Icons.tune_rounded,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Tombol sekunder ditekan.',
                      type: AppSnackbarType.information,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Tombol Outline',
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Tombol outline ditekan.',
                      type: AppSnackbarType.information,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Tombol Bahaya',
                  variant: AppButtonVariant.danger,
                  leadingIcon: Icons.delete_outline_rounded,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Aksi bahaya contoh ditekan.',
                      type: AppSnackbarType.warning,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s12),
                const AppButton(label: 'Tombol Nonaktif', onPressed: null),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Tombol Loading',
                  isLoading: true,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'Input & Pencarian',
            subtitle: 'Isian #F2F3FF, visibilitas kata sandi, dan validasi',
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: Form(
              key: _validationFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppTextField(
                    label: 'Email Contoh',
                    hintText: 'contoh: pengguna@pos.local',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  const AppTextField(
                    label: 'Kata Sandi Contoh',
                    hintText: 'Minimal 6 karakter',
                    prefixIcon: Icons.lock_outline_rounded,
                    enablePasswordToggle: true,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Text(
                    'Pencarian Produk',
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  AppSearchField(
                    controller: _searchController,
                    hintText: 'Cari nama atau SKU...',
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    onClear: () {
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  ),
                  if (_searchQuery.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      'Kata kunci aktif: "$_searchQuery"',
                      style: AppTypography.caption,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.s16),
                  AppTextField(
                    controller: _validatedInputController,
                    label: 'Validasi Wajib Isi',
                    hintText: 'Kosongkan lalu tekan cek validasi',
                    prefixIcon: Icons.edit_outlined,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Kolom ini wajib diisi untuk contoh validasi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  const AppTextField(
                    label: 'Contoh Pesan Error Statis',
                    hintText: 'Input tidak valid',
                    prefixIcon: Icons.warning_amber_rounded,
                    errorText: 'Format nominal contoh harus lebih dari nol.',
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  AppButton(
                    label: 'Periksa Validasi Form',
                    variant: AppButtonVariant.secondary,
                    onPressed: () {
                      final isValid =
                          _validationFormKey.currentState?.validate() ?? false;
                      if (isValid) {
                        AppSnackbar.show(
                          context,
                          message: 'Validasi input berhasil.',
                          type: AppSnackbarType.success,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'Kontrol Segmen & Lencana',
            subtitle: 'Pilihan segmen generik serta lencana status',
          ),
          const SizedBox(height: AppSpacing.s12),
          AppSegmentedControl<String>(
            selectedValue: _segmentValue,
            onChanged: (value) {
              setState(() {
                _segmentValue = value;
              });
            },
            options: const [
              AppSegmentOption(
                value: 'semua',
                label: 'Semua',
                icon: Icons.apps_rounded,
              ),
              AppSegmentOption(
                value: 'aktif',
                label: 'Aktif',
                icon: Icons.check_circle_outline_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text('Segmen terpilih: $_segmentValue', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.s16),
          const _StatusBadgeGroup(),
          const SizedBox(height: AppSpacing.s24),
          AppSectionHeader(
            title: 'Kartu & Contoh Item',
            subtitle: 'AppCard standar, interaktif, dan kartu produk contoh',
            actionLabel: 'Lihat Semua',
            onAction: () {
              AppSnackbar.show(
                context,
                message: 'Aksi header bagian ditekan.',
                type: AppSnackbarType.information,
              );
            },
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kartu Standar', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  'Permukaan putih bersih dengan border tipis #E5E7F2 dan radius 16 dp.',
                  style: AppTypography.bodySecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            showShadow: true,
            onTap: () {
              setState(() {
                _cardTapCount += 1;
              });
            },
            child: Row(
              children: [
                Container(
                  width: AppDimensions.iconContainerSmall,
                  height: AppDimensions.iconContainerSmall,
                  decoration: BoxDecoration(
                    color: AppColors.secondarySurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.touch_app_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kartu Interaktif', style: AppTypography.cardTitle),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        'Ketuk untuk menguji ripple (jumlah ketuk: $_cardTapCount).',
                        style: AppTypography.bodySecondary,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            showShadow: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.secondarySurface,
                    borderRadius: BorderRadius.circular(
                      AppRadius.iconContainer,
                    ),
                  ),
                  child: const Icon(
                    Icons.ramen_dining_rounded,
                    color: AppColors.primary,
                    size: AppDimensions.iconLarge + 4,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Indomie Goreng', style: AppTypography.cardTitle),
                      const SizedBox(height: AppSpacing.s4),
                      Text('Rp3.500', style: AppTypography.productPrice),
                      const SizedBox(height: AppSpacing.s8),
                      const Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('Stok: 25', style: AppTypography.caption),
                          AppBadge(
                            label: 'Aman',
                            variant: AppBadgeVariant.success,
                            icon: Icons.check_circle_outline_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InteraksiTab extends StatefulWidget {
  const _InteraksiTab();

  @override
  State<_InteraksiTab> createState() => _InteraksiTabState();
}

class _InteraksiTabState extends State<_InteraksiTab> {
  String _lastDialogResult = 'Belum ada dialog yang dijalankan.';
  String _sheetInputResult = 'Belum ada input dari bottom sheet.';
  bool _showRecoveredState = false;

  Future<void> _openConfirmDialog() async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Konfirmasi Aksi',
      description: 'Apakah Anda ingin melanjutkan tindakan contoh ini?',
      icon: Icons.help_outline_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Lanjutkan',
    );
    if (!mounted) return;
    setState(() {
      _lastDialogResult = confirmed == true
          ? 'Dialog konfirmasi disetujui.'
          : 'Dialog konfirmasi dibatalkan.';
    });
  }

  Future<void> _openDestructiveDialog() async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Hapus Contoh Data?',
      description: 'Ini hanya simulasi UI dialog destruktif. Tidak ada data nyata yang diubah.',
      icon: Icons.warning_amber_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Ya, Hapus',
      isDestructive: true,
    );
    if (!mounted) return;
    setState(() {
      _lastDialogResult = confirmed == true
          ? 'Dialog destruktif dikonfirmasi.'
          : 'Dialog destruktif dibatalkan.';
    });
  }

  Future<void> _openInfoBottomSheet() async {
    await AppBottomSheet.show<void>(
      context,
      title: 'Detail Lembar Bawah',
      builder: (sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Komponen AppBottomSheet mendukung drag handle, SafeArea, sudut atas 24 dp, dan scroll otomatis pada layar ringkas.',
              style: AppTypography.body,
            ),
            const SizedBox(height: AppSpacing.s20),
            AppButton(
              label: 'Tutup Lembar Bawah',
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openInputBottomSheet() async {
    final result = await AppBottomSheet.show<String>(
      context,
      title: 'Catatan Contoh',
      builder: (sheetContext) => const _BottomSheetInputForm(),
    );
    if (!mounted || result == null) return;
    setState(() {
      _sheetInputResult = 'Nilai catatan contoh: "$result"';
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s20,
        AppSpacing.s16,
        AppSpacing.s32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            title: 'Dialog & Bottom Sheet',
            subtitle: 'Uji interaksi modal aman di layar ringkas',
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppButton(
                  label: 'Dialog Konfirmasi',
                  variant: AppButtonVariant.primary,
                  leadingIcon: Icons.check_circle_outline_rounded,
                  onPressed: _openConfirmDialog,
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Dialog Destruktif',
                  variant: AppButtonVariant.danger,
                  leadingIcon: Icons.delete_forever_outlined,
                  onPressed: _openDestructiveDialog,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(_lastDialogResult, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.s16),
                const Divider(),
                const SizedBox(height: AppSpacing.s16),
                AppButton(
                  label: 'Buka Bottom Sheet',
                  variant: AppButtonVariant.secondary,
                  leadingIcon: Icons.vertical_align_top_rounded,
                  onPressed: _openInfoBottomSheet,
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Bottom Sheet dengan Input',
                  variant: AppButtonVariant.outline,
                  leadingIcon: Icons.edit_note_rounded,
                  onPressed: _openInputBottomSheet,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(_sheetInputResult, style: AppTypography.caption),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'Snackbar Umpan Balik',
            subtitle: 'Menutup snackbar aktif sebelum menampilkan yang baru',
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppButton(
                  label: 'Snackbar Sukses',
                  variant: AppButtonVariant.primary,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Contoh perubahan berhasil disimpan.',
                      type: AppSnackbarType.success,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Snackbar Peringatan',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Stok contoh mendekati batas minimum.',
                      type: AppSnackbarType.warning,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  label: 'Snackbar Error',
                  variant: AppButtonVariant.danger,
                  onPressed: () {
                    AppSnackbar.show(
                      context,
                      message: 'Gagal memproses permintaan contoh.',
                      type: AppSnackbarType.error,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'State Kosong, Galat, & Memuat',
            subtitle: 'Umpan balik kondisi data secara konsisten',
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Belum Ada Data',
              description: 'Daftar contoh masih kosong. Tambahkan data atau segarkan tampilan.',
              actionLabel: 'Segarkan Contoh',
              onAction: () {
                AppSnackbar.show(
                  context,
                  message: 'Aksi state kosong dijalankan.',
                  type: AppSnackbarType.information,
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            child: _showRecoveredState
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppBadge(
                        label: 'Pemulihan Berhasil',
                        variant: AppBadgeVariant.success,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      Text(
                        'Aksi Coba Lagi berhasil memulihkan state pratinjau.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySecondary,
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      AppButton(
                        label: 'Tampilkan Error Lagi',
                        variant: AppButtonVariant.outline,
                        isFullWidth: false,
                        onPressed: () {
                          setState(() {
                            _showRecoveredState = false;
                          });
                        },
                      ),
                    ],
                  )
                : AppErrorState(
                    message: 'Tidak dapat memuat pratinjau sementara. Silakan coba lagi.',
                    onRetry: () {
                      setState(() {
                        _showRecoveredState = true;
                      });
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.s12),
          const AppCard(
            child: AppLoadingState(message: 'Memuat data contoh...'),
          ),
        ],
      ),
    );
  }
}

class _BottomSheetInputForm extends StatefulWidget {
  const _BottomSheetInputForm();

  @override
  State<_BottomSheetInputForm> createState() => _BottomSheetInputFormState();
}

class _BottomSheetInputFormState extends State<_BottomSheetInputForm> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppTextField(
          controller: _noteController,
          label: 'Catatan Tambahan',
          hintText: 'Tulis catatan singkat...',
          prefixIcon: Icons.note_alt_outlined,
        ),
        const SizedBox(height: AppSpacing.s16),
        AppButton(
          label: 'Simpan Catatan',
          onPressed: () {
            final value = _noteController.text.trim();
            Navigator.of(context).pop(value.isEmpty ? 'Catatan kosong' : value);
          },
        ),
      ],
    );
  }
}
