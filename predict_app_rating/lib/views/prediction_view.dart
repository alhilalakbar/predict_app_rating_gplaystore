
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../view_models/prediction_view_model.dart';

class PredictionView extends StatefulWidget {
  const PredictionView({super.key});

  @override
  State<PredictionView> createState() => _PredictionViewState();
}

class _PredictionViewState extends State<PredictionView> {
  final _formKey = GlobalKey<FormState>();
  final _ratingCountCtrl = TextEditingController();
  final _installsCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _sizeCtrl = TextEditingController();
  final _resultKey = GlobalKey();

  @override
  void dispose() {
    _ratingCountCtrl.dispose();
    _installsCtrl.dispose();
    _priceCtrl.dispose();
    _sizeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<PredictionViewModel>();

    await vm.predict(
      ratingCount: int.parse(_ratingCountCtrl.text),
      installs: int.parse(_installsCtrl.text),
      price: vm.free ? 0 : double.parse(_priceCtrl.text),
      size: double.parse(_sizeCtrl.text),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _resultKey.currentContext;
      if (mounted && ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _reset() {
    _formKey.currentState?.reset();
    _ratingCountCtrl.clear();
    _installsCtrl.clear();
    _priceCtrl.clear();
    _sizeCtrl.clear();
    context.read<PredictionViewModel>().reset();
  }

  InputDecoration _dec(
    String label,
    IconData icon, {
    String? hint,
    String? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  String? _requiredInt(String? v) {
    if (v == null || v.trim().isEmpty) return 'Wajib diisi';
    if (int.tryParse(v) == null) return 'Masukkan angka bulat';
    return null;
  }

  String? _requiredDouble(String? v) {
    if (v == null || v.trim().isEmpty) return 'Wajib diisi';
    if (double.tryParse(v) == null) {
      return 'Masukkan angka yang valid';
    }
    return null;
  }

  String? _validateRatingCount(
    String? v,
    PredictionViewModel vm,
  ) {
    final err = _requiredInt(v);
    if (err != null) return err;

    final ratingCount = int.parse(v!);

    if (vm.selectedMode == PredictionMode.model2 &&
        ratingCount <= 0) {
      return 'Rating Count harus lebih dari 0 untuk Model 2';
    }

    final installs = int.tryParse(_installsCtrl.text);

    if (installs != null && ratingCount > installs) {
      return 'Tidak boleh melebihi jumlah install';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PredictionViewModel>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(scheme),
                    const SizedBox(height: 16),

                    _modeSelector(vm),
                    const SizedBox(height: 16),

                    _SectionCard(
                      title: 'Informasi Dasar',
                      icon: Icons.apps_rounded,
                      children: [
                        DropdownButtonFormField<String>(
                          // ignore: deprecated_member_use
                          value: vm.category,
                          isExpanded: true,
                          menuMaxHeight: 320,
                          decoration: _dec(
                            'Kategori',
                            Icons.category_outlined,
                          ),
                          items: PredictionViewModel.categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c),
                                ),
                              )
                              .toList(),
                          onChanged: vm.setCategory,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          // ignore: deprecated_member_use
                          value: vm.contentRating,
                          isExpanded: true,
                          decoration: _dec(
                            'Rating Konten',
                            Icons.family_restroom_outlined,
                          ),
                          items: PredictionViewModel.contentRatings
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c),
                                ),
                              )
                              .toList(),
                          onChanged: vm.setContentRating,
                        ),
                      ],
                    ),

                    _SectionCard(
                      title: 'Popularitas',
                      icon: Icons.trending_up_rounded,
                      children: [
                        TextFormField(
                          controller: _installsCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _dec(
                            'Jumlah Install',
                            Icons.download_rounded,
                            hint: 'contoh: 10000',
                          ),
                          validator: _requiredInt,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _ratingCountCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _dec(
                            'Jumlah Pemberi Rating',
                            Icons.people_alt_outlined,
                            hint: vm.selectedMode ==
                                    PredictionMode.model1
                                ? 'Boleh 0 untuk Model 1'
                                : 'Minimal 1 untuk Model 2',
                          ),
                          validator: (v) =>
                              _validateRatingCount(v, vm),
                        ),
                        const SizedBox(height: 8),
                        _ratingCountInformation(vm),
                      ],
                    ),

                    _SectionCard(
                      title: 'Harga & Ukuran',
                      icon: Icons.sell_outlined,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Aplikasi Gratis'),
                          subtitle: Text(
                            vm.free
                                ? 'Harga otomatis Rp 0 / \$0'
                                : 'Isi harga di bawah',
                          ),
                          value: vm.free,
                          onChanged: vm.setFree,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _priceCtrl,
                          enabled: !vm.free,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d*'),
                            ),
                          ],
                          decoration: _dec(
                            'Harga',
                            Icons.attach_money_rounded,
                            hint: 'contoh: 2.99',
                            suffix: 'USD',
                          ),
                          validator: (v) {
                            if (vm.free) return null;

                            final err = _requiredDouble(v);
                            if (err != null) return err;

                            if (double.parse(v!) <= 0) {
                              return 'Harga harus lebih dari 0';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _sizeCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d*'),
                            ),
                          ],
                          decoration: _dec(
                            'Ukuran Aplikasi',
                            Icons.sd_storage_outlined,
                            hint: 'contoh: 25.5',
                            suffix: 'MB',
                          ),
                          validator: (v) {
                            final err = _requiredDouble(v);
                            if (err != null) return err;

                            if (double.parse(v!) <= 0) {
                              return 'Ukuran harus lebih dari 0';
                            }

                            return null;
                          },
                        ),
                      ],
                    ),

                    _SectionCard(
                      title: 'Fitur Monetisasi',
                      icon: Icons.payments_outlined,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Mengandung Iklan'),
                          value: vm.adSupported,
                          onChanged: vm.setAdSupported,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Pembelian Dalam Aplikasi',
                          ),
                          value: vm.inAppPurchases,
                          onChanged: vm.setInAppPurchases,
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: FilledButton.icon(
                            onPressed:
                                vm.isLoading ? null : _submit,
                            style: FilledButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                            ),
                            icon: vm.isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.auto_awesome_rounded,
                                  ),
                            label: Text(
                              vm.isLoading
                                  ? 'Memprediksi...'
                                  : 'Prediksi Rating',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: OutlinedButton(
                            onPressed:
                                vm.isLoading ? null : _reset,
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                            ),
                            child: const Icon(
                              Icons.refresh_rounded,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    KeyedSubtree(
                      key: _resultKey,
                      child: _resultArea(vm),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.star_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prediksi Rating Aplikasi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Isi data aplikasi Play Store, lalu lihat estimasi rating-nya.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeSelector(PredictionViewModel vm) {
    return _SectionCard(
      title: 'Model Machine Learning',
      icon: Icons.memory_rounded,
      children: [
        DropdownButtonFormField<PredictionMode>(
          // ignore: deprecated_member_use
          value: vm.selectedMode,
          isExpanded: true,
          decoration: _dec(
            'Pilih Model Prediksi',
            Icons.analytics_outlined,
          ),
          items: const [
            DropdownMenuItem(
              value: PredictionMode.model1,
              child: Text(
                'Model 1 - Dengan Rating Count = 0',
              ),
            ),
            DropdownMenuItem(
              value: PredictionMode.model2,
              child: Text(
                'Model 2 - Tanpa Rating Count = 0',
              ),
            ),
          ],
          onChanged: (mode) {
            if (mode != null) {
              vm.setMode(mode);
              _formKey.currentState?.validate();
            }
          },
        ),
        const SizedBox(height: 8),
        Text(
          vm.selectedMode == PredictionMode.model1
              ? 'Model ini menerima aplikasi dengan Rating Count = 0 maupun lebih dari 0.'
              : 'Model ini hanya menerima aplikasi dengan Rating Count lebih dari 0.',
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _ratingCountInformation(PredictionViewModel vm) {
    final scheme = Theme.of(context).colorScheme;

    final message = vm.selectedMode == PredictionMode.model1
        ? 'Model 1 dapat menerima Rating Count = 0.'
        : 'Model 2 hanya menerima Rating Count lebih dari 0.';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultArea(PredictionViewModel vm) {
    switch (vm.status) {
      case PredictionStatus.success:
        final result = vm.selectedMode == PredictionMode.model1
            ? vm.model1Result
            : vm.model2Result;

        if (result == null) {
          return const SizedBox.shrink();
        }

        return _ResultCard(
          rating: result.rating,
          label: vm.selectedMode == PredictionMode.model1
              ? 'Model 1 - Dengan Rating Count = 0'
              : 'Model 2 - Tanpa Rating Count = 0',
        );

      case PredictionStatus.error:
        return _ErrorCard(
          message: vm.errorMessage ?? 'Terjadi kesalahan.',
        );

      default:
        return const SizedBox.shrink();
    }
  }
}

// ======================= Widget pendukung =======================

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.rating,
    required this.label,
  });

  final double rating;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: scheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              'Estimasi Rating',
              style: TextStyle(
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              rating.toStringAsFixed(2),
              style: TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.bold,
                color: scheme.onPrimaryContainer,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final v = rating - i;

                final icon = v >= 0.75
                    ? Icons.star_rounded
                    : v >= 0.25
                        ? Icons.star_half_rounded
                        : Icons.star_outline_rounded;

                return Icon(
                  icon,
                  color: Colors.amber.shade700,
                  size: 36,
                );
              }),
            ),
            const SizedBox(height: 12),
            Chip(
              label: Text(label),
              backgroundColor: scheme.surface,
            ),
            const SizedBox(height: 8),
            Text(
              'Ini hanya perkiraan dari model machine learning, '
              'bukan rating sebenarnya.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onPrimaryContainer
                    .withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: scheme.errorContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: scheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
