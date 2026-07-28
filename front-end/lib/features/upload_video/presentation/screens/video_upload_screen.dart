import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/video_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../infractions/domain/providers/infractions_provider.dart';
import '../../../vehicles/domain/providers/vehicles_provider.dart';
import '../../../dashboard/domain/providers/dashboard_provider.dart';

class VideoUploadScreen extends ConsumerStatefulWidget {
  const VideoUploadScreen({super.key});

  @override
  ConsumerState<VideoUploadScreen> createState() => _VideoUploadScreenState();
}

class _VideoUploadScreenState extends ConsumerState<VideoUploadScreen> {
  Uint8List? _fileBytes;
  String? _fileName;
  int? _fileSize;
  final _locationCtrl = TextEditingController();

  @override
  void dispose() {
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
      withData: true, // ensures bytes are loaded on web
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      setState(() {
        _fileBytes = file.bytes;
        _fileName = file.name;
        _fileSize = file.size;
      });
    }
  }

  Future<void> _upload({bool redlight = false}) async {
    if (_fileBytes == null || _fileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une vidéo.')),
      );
      return;
    }
    await ref.read(uploadProvider.notifier).upload(
          _fileBytes!,
          _fileName!,
          location: _locationCtrl.text.isNotEmpty
              ? _locationCtrl.text.trim()
              : null,
          redlight: redlight,
        );
  }

  @override
  Widget build(BuildContext context) {
    final uploadState = ref.watch(uploadProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fileSelected = _fileBytes != null;

    // Navigate to the infractions list on success
    ref.listen(uploadProvider, (prev, next) {
      if (next.status == UploadStatus.success && next.result != null) {
        // Refresh cached lists so the new infractions/vehicles show up
        // without requiring a manual pull-to-refresh.
        ref.invalidate(infractionsListProvider);
        ref.invalidate(vehiclesListProvider);
        ref.invalidate(dashboardStatsProvider);
        ref.invalidate(recentActivitiesProvider);

        Future.delayed(const Duration(milliseconds: 1200), () {
          if (mounted) {
            context.go('/infractions');
            ref.read(uploadProvider.notifier).reset();
          }
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload vidéo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(Icons.videocam_rounded,
                      color: Colors.white, size: 48),
                  const SizedBox(height: 12),
                  const Text(
                    'Analyse IA de vidéo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Cairo',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Téléversez une vidéo pour détecter automatiquement les infractions routières.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
                      fontFamily: 'Cairo',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // File picker
            Text('Vidéo *', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: uploadState.status == UploadStatus.uploading
                  ? null
                  : _pickFile,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                height: 140,
                decoration: BoxDecoration(
                  color: fileSelected
                      ? AppColors.primary.withValues(alpha: 0.08)
                      : isDark
                          ? AppColors.cardDark
                          : AppColors.bgLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: fileSelected
                        ? AppColors.primary
                        : isDark
                            ? AppColors.dividerDark
                            : AppColors.dividerLight,
                    width: fileSelected ? 2 : 1,
                  ),
                ),
                child: fileSelected
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              color: AppColors.primary, size: 36),
                          const SizedBox(height: 10),
                          Text(
                            _fileName ?? '',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.primary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _fileSize != null
                                ? '${(_fileSize! / 1024 / 1024).toStringAsFixed(1)} MB'
                                : '',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Appuyer pour changer',
                            style: TextStyle(
                              color: AppColors.primary.withValues(alpha: 0.7),
                              fontSize: 12,
                              fontFamily: 'Cairo',
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cloud_upload_rounded,
                              size: 40,
                              color: isDark
                                  ? AppColors.textMutedDark
                                  : AppColors.textMutedLight),
                          const SizedBox(height: 10),
                          Text(
                            'Sélectionner une vidéo',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Cairo',
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'MP4, AVI, MOV — max 100 MB',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            AppTextField(
              label: 'Localisation (optionnel)',
              hint: 'Ex: Autoroute Est, Alger',
              controller: _locationCtrl,
              prefixIcon: const Icon(Icons.location_on_outlined),
            ),
            const SizedBox(height: 28),

            // Progress / status / action button
            if (uploadState.status == UploadStatus.uploading) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    uploadState.progress < 0.95
                        ? 'Envoi en cours...'
                        : "Analyse IA en cours... (peut prendre plusieurs minutes)",
                    style: const TextStyle(fontFamily: 'Cairo'),
                  ),
                  Text(
                    '${(uploadState.progress * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: uploadState.progress < 0.95 ? uploadState.progress : null,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  color: AppColors.primary,
                  minHeight: 8,
                ),
              ),
            ] else if (uploadState.status == UploadStatus.success) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (uploadState.result?.infractionsCount ?? 0) > 0
                            ? '${uploadState.result!.infractionsCount} infraction(s) détectée(s)!'
                            : 'Vidéo analysée — aucune infraction détectée.',
                        style: const TextStyle(
                          color: AppColors.success,
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (uploadState.status == UploadStatus.error) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.danger),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        uploadState.errorMessage ?? "Erreur lors de l'envoi.",
                        style: const TextStyle(
                            color: AppColors.danger, fontFamily: 'Cairo'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: "Réessayer",
                onPressed: () => _upload(),
                icon: Icons.refresh_rounded,
              ),
            ] else
              Column(
                children: [
                  AppButton(
                    label: "Analyser (Vitesse)",
                    onPressed: () => _upload(),
                    icon: Icons.speed_rounded,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: "Analyser (Feu rouge)",
                    onPressed: () => _upload(redlight: true),
                    icon: Icons.traffic_rounded,
                    variant: AppButtonVariant.secondary,
                  ),
                ],
              ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
