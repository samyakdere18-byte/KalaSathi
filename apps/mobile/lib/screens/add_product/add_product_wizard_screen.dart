import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kalasathi_mobile/l10n/app_localizations.dart';
import 'package:kalasathi_mobile/providers/auth_provider.dart';
import 'package:kalasathi_mobile/providers/product_wizard_provider.dart';
import 'package:kalasathi_mobile/screens/onboarding_screen.dart';
import 'package:kalasathi_mobile/services/voice_guidance_service.dart';
import 'package:kalasathi_mobile/theme/app_theme.dart';
import 'package:kalasathi_mobile/widgets/image_comparison_slider.dart';
import 'package:kalasathi_mobile/widgets/voice_help_fab.dart';

class AddProductWizardScreen extends StatefulWidget {
  final int? initialStep;
  const AddProductWizardScreen({super.key, this.initialStep});

  @override
  State<AddProductWizardScreen> createState() => _AddProductWizardScreenState();
}

class _AddProductWizardScreenState extends State<AddProductWizardScreen> {
  static const List<Map<String, String>> _regionalVoiceLanguages = [
    {'code': 'hi', 'name': 'Hindi (हिन्दी)'},
    {'code': 'mr', 'name': 'Marathi (मराठी)'},
    {'code': 'en', 'name': 'English'},
    {'code': 'bn', 'name': 'Bengali (বাংলা)'},
    {'code': 'ta', 'name': 'Tamil (தமிழ்)'},
    {'code': 'te', 'name': 'Telugu (తెలుగు)'},
    {'code': 'kn', 'name': 'Kannada (ಕನ್ನಡ)'},
    {'code': 'ml', 'name': 'Malayalam (മലയാളം)'},
    {'code': 'gu', 'name': 'Gujarati (ગુજરાતી)'},
    {'code': 'pa', 'name': 'Punjabi (ਪੰਜਾਬੀ)'},
    {'code': 'or', 'name': 'Odia (ଓଡ଼ିଆ)'},
    {'code': 'as', 'name': 'Assamese (অসমীয়া)'},
  ];

  late int _localStep;
  late final TextEditingController _customPriceCtrl;
  late final TextEditingController _englishDescriptionCtrl;
  late final TextEditingController _finalPriceCtrl;
  final FocusNode _englishDescriptionFocus = FocusNode();
  final FocusNode _finalPriceFocus = FocusNode();

  String _localizedCopy(
    AuthProvider auth, {
    required String english,
    required String hindi,
    required String marathi,
  }) {
    switch (auth.selectedLanguage) {
      case 'mr':
        return marathi;
      case 'hi':
        return hindi;
      default:
        return english;
    }
  }

  String _categoryLabel(ProductWizardProvider wizard) {
    for (final category in wizard.categories) {
      if (category['slug'] == wizard.categorySlug) {
        return category['name']?.toString() ?? wizard.categorySlug;
      }
    }
    return wizard.categorySlug;
  }

  @override
  void initState() {
    super.initState();
    _localStep = widget.initialStep ?? 0;
    _customPriceCtrl = TextEditingController();
    _englishDescriptionCtrl = TextEditingController();
    _finalPriceCtrl = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final wizard = Provider.of<ProductWizardProvider>(context, listen: false);
      final language =
          Provider.of<AuthProvider>(context, listen: false).selectedLanguage;
      if (widget.initialStep != null && widget.initialStep! > 0) {
        wizard.goToStep(widget.initialStep!);
      } else {
        wizard.resetWizard();
      }
      wizard.loadCategories();
      wizard.loadSpeechLocales(preferredLanguage: language);
    });
  }

  @override
  void dispose() {
    _customPriceCtrl.dispose();
    _englishDescriptionCtrl.dispose();
    _finalPriceCtrl.dispose();
    _englishDescriptionFocus.dispose();
    _finalPriceFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wizard = Provider.of<ProductWizardProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    if (!_englishDescriptionFocus.hasFocus &&
        _englishDescriptionCtrl.text != wizard.descriptionEn) {
      _englishDescriptionCtrl.text = wizard.descriptionEn;
    }
    final finalPriceText =
        wizard.acceptedPrice > 0 ? wizard.acceptedPrice.toStringAsFixed(0) : '';
    if (!_finalPriceFocus.hasFocus && _finalPriceCtrl.text != finalPriceText) {
      _finalPriceCtrl.text = finalPriceText;
    }

    final currentStep = wizard.currentStep != 0 ? wizard.currentStep : _localStep;
    final stepTitles = [
      l10n.translate('stepCamera'),
      l10n.translate('stepStudio'),
      l10n.translate('stepVoice'),
      l10n.translate('stepPricing'),
      l10n.translate('stepPublish'),
    ];

    final stepHelp = [
      l10n.translate('helpCamera'),
      l10n.translate('helpStudio'),
      l10n.translate('helpVoice'),
      l10n.translate('helpPricing'),
      l10n.translate('helpPublish'),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundSand,
      appBar: AppBar(
        title: Text(stepTitles[currentStep]),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: wizard.isPublishing
              ? null
              : () {
                  if (currentStep > 0 && !wizard.isPublished) {
                    wizard.previousStep();
                    setState(() => _localStep = wizard.currentStep);
                  } else {
                    Navigator.pop(context);
                  }
                },
        ),
      ),
      floatingActionButton: VoiceHelpFab(
        customMessage: stepHelp[currentStep],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ─── Progress Bar ────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: List.generate(5, (index) {
                  final isPassed = index <= currentStep;
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 6,
                      decoration: BoxDecoration(
                        color: isPassed
                            ? AppTheme.terracotta
                            : AppTheme.borderWarm,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 10),

            // ─── Step Content ────────────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey('wizard_step_${wizard.currentStep}'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: _buildStepContent(wizard, l10n, auth),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(
      ProductWizardProvider wizard, AppLocalizations l10n, AuthProvider auth) {
    final step = wizard.currentStep != 0 ? wizard.currentStep : _localStep;
    switch (step) {
      case 0:
        return _buildCameraStep(wizard, l10n, auth);
      case 1:
        return _buildStudioStep(wizard, l10n, auth);
      case 2:
        return _buildVoiceStep(wizard, l10n, auth);
      case 3:
        return _buildPricingStep(wizard, l10n, auth);
      case 4:
        return _buildPublishStep(wizard, l10n, auth);
      default:
        return const SizedBox.shrink();
    }
  }

  // ─── Step 1: Smart Camera ──────────────────────────────────────────────────
  Widget _buildCameraStep(
      ProductWizardProvider wizard, AppLocalizations l10n, AuthProvider auth) {
    final hasPhoto = wizard.photos.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Camera / Image Preview Card
        Container(
          width: double.infinity,
          height: 270,
          decoration: BoxDecoration(
            color: const Color(0xFF1E1C1A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: hasPhoto
                  ? AppTheme.terracotta
                  : AppTheme.terracotta.withOpacity(0.4),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (hasPhoto) ...[
                // Captured photo preview
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.memory(
                    wizard.photos.first,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                // Badge: Original Photo Verified
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: AppTheme.successGreen, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded,
                            color: AppTheme.successGreen, size: 16),
                        SizedBox(width: 6),
                        Text(
                          _localizedCopy(auth,
                              english: 'Original photo ready',
                              hindi: 'मूल तस्वीर तैयार',
                              marathi: 'मूळ फोटो तयार'),
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                // Professional Viewfinder Simulation
                Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: AppTheme.turmeric.withOpacity(0.5), width: 1.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Stack(
                    children: [
                      // Framing corners
                      Positioned(
                        top: 0,
                        left: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                              left: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                              right: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                              left: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                              right: BorderSide(
                                  color: AppTheme.turmeric, width: 3),
                            ),
                          ),
                        ),
                      ),
                      const Center(
                        child: Icon(Icons.photo_camera_rounded,
                            size: 76, color: Color(0xFFC85A32)),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 20,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      l10n.translate('cameraKeepInFrame'),
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Native Capture and Gallery Buttons
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.camera_alt_rounded, size: 22),
                label: Text(hasPhoto
                    ? l10n.translate('cameraRetake')
                    : l10n.translate('capturePhoto')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.terracotta,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: wizard.isUploadingPhoto
                    ? null
                    : () async {
                        final success = await wizard.pickImageFromCamera(
                            token: auth.authToken);
                        if (!mounted) return;
                        if (success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.translate('cameraCaptured')),
                              duration: Duration(seconds: 1),
                              backgroundColor: AppTheme.successGreen,
                            ),
                          );
                        } else {
                          if (wizard.lastCameraError != null) {
                            _showCameraPermissionDialog(
                                context, wizard.lastCameraError!);
                          } else if (wizard.photoUploadError != null) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(wizard.photoUploadError!)));
                          }
                        }
                      },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.photo_library_rounded,
                    size: 22, color: AppTheme.terracotta),
                label: Text(
                  hasPhoto
                      ? l10n.translate('cameraChangeFromGallery')
                      : l10n.translate('cameraChooseFromGallery'),
                  style: const TextStyle(
                      color: AppTheme.terracotta, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  side:
                      const BorderSide(color: AppTheme.terracotta, width: 1.8),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: wizard.isUploadingPhoto
                    ? null
                    : () async {
                        final success = await wizard.pickImageFromGallery(
                            token: auth.authToken);
                        if (!mounted) return;
                        if (success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text(l10n.translate('cameraImageSelected')),
                              duration: Duration(seconds: 1),
                              backgroundColor: AppTheme.successGreen,
                            ),
                          );
                        } else {
                          if (wizard.lastCameraError != null) {
                            _showGalleryPermissionDialog(
                                context, wizard.lastCameraError!);
                          } else if (wizard.photoUploadError != null) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(wizard.photoUploadError!)));
                          }
                        }
                      },
              ),
            ),
          ],
        ),

        if (wizard.categoriesError != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _localizedCopy(
                      auth,
                      english:
                          'Product categories could not be loaded. Please retry.',
                      hindi:
                          'उत्पाद श्रेणियां लोड नहीं हुईं। कृपया फिर से प्रयास करें।',
                      marathi:
                          'उत्पादनाचे वर्ग लोड झाले नाहीत. पुन्हा प्रयत्न करा.',
                    ),
                    style: TextStyle(color: Colors.red.shade800),
                  ),
                ),
                TextButton(
                  onPressed:
                      wizard.isLoadingCategories ? null : wizard.loadCategories,
                  child: Text(_localizedCopy(
                    auth,
                    english: 'Retry',
                    hindi: 'फिर से प्रयास करें',
                    marathi: 'पुन्हा प्रयत्न करा',
                  )),
                ),
              ],
            ),
          ),
        ],

        if (wizard.isUploadingPhoto) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(color: AppTheme.terracotta),
          const SizedBox(height: 6),
          const Text('Uploading original photo to your draft…',
              textAlign: TextAlign.center),
        ],
        if (wizard.photoUploadError != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Expanded(
                    child: Text(wizard.photoUploadError!,
                        style: TextStyle(color: Colors.red.shade800))),
                if (wizard.canRetryPhotoUpload &&
                    wizard.photoUploadRequiresAuthentication)
                  TextButton(
                    onPressed: wizard.isUploadingPhoto
                        ? null
                        : () async {
                            final phone =
                                auth.artisanProfile?['phone']?.toString();
                            await auth.logout();
                            if (!mounted) return;
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OnboardingScreen(
                                  initialPhone: phone,
                                  popOnSuccess: true,
                                ),
                              ),
                            );
                          },
                    child: const Text('Sign in again'),
                  )
                else if (wizard.canRetryPhotoUpload)
                  TextButton(
                    onPressed: wizard.isUploadingPhoto
                        ? null
                        : () => wizard.retryPhotoUpload(auth.authToken),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
        ],

        if (hasPhoto) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              icon: const Icon(Icons.delete_outline_rounded,
                  size: 18, color: Colors.redAccent),
              label: Text(
                l10n.translate('cameraRemovePhoto'),
                style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
              ),
              onPressed: wizard.isUploadingPhoto
                  ? null
                  : () async {
                      final removed =
                          await wizard.clearPhotos(token: auth.authToken);
                      if (!mounted) return;
                      if (!removed && wizard.photoUploadError != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(wizard.photoUploadError!)));
                      }
                    },
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Continue to AI Studio Button (Enabled when photo is selected)
        ElevatedButton.icon(
          icon: const Icon(Icons.auto_awesome_rounded, size: 24),
          label: Text(
            !hasPhoto
                ? l10n.translate('cameraTakeOrChooseFirst')
                : l10n.translate('cameraContinueDetails'),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: hasPhoto
                ? AppTheme.indigo
                : Colors.grey.shade400,
            minimumSize: const Size.fromHeight(56),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: hasPhoto
              ? () {
                  wizard.nextStep();
                }
              : null,
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  // ─── Step 2: Dedicated AI Photo Studio & WhatsApp-like Customization ──────
  Widget _buildStudioStep(
      ProductWizardProvider wizard, AppLocalizations l10n, AuthProvider auth) {
    final hasPhoto = wizard.photos.isNotEmpty;
    final originalBytes = hasPhoto ? wizard.photos.first : null;
    final currentStudioB64 = wizard.currentStudioImageBase64;
    final cutoutB64 = wizard.cutoutBase64;

    Uint8List? displayBytes;
    if (wizard.showOriginal && originalBytes != null) {
      displayBytes = originalBytes;
    } else if (currentStudioB64 != null) {
      try {
        final clean = currentStudioB64.contains(',')
            ? currentStudioB64.split(',').last
            : currentStudioB64;
        displayBytes = base64Decode(clean);
      } catch (_) {
        displayBytes = originalBytes;
      }
    } else {
      displayBytes = originalBytes;
    }

    final backgroundOptions = [
      {'id': 'transparent', 'name': 'Transparent', 'color': Colors.transparent, 'isTexture': false, 'isCustom': false, 'icon': Icons.grid_4x4_rounded},
      {'id': 'white', 'name': 'White', 'color': const Color(0xFFFFFFFF), 'isTexture': false, 'isCustom': false},
      {'id': 'cream', 'name': 'Cream', 'color': const Color(0xFFFFFDD0), 'isTexture': false, 'isCustom': false},
      {'id': 'beige', 'name': 'Beige', 'color': const Color(0xFFF5F5DC), 'isTexture': false, 'isCustom': false},
      {'id': 'light_grey', 'name': 'Light Grey', 'color': const Color(0xFFE0E0E0), 'isTexture': false, 'isCustom': false},
      {'id': 'pastel_pink', 'name': 'Pastel Pink', 'color': const Color(0xFFFFD1DC), 'isTexture': false, 'isCustom': false},
      {'id': 'pastel_blue', 'name': 'Pastel Blue', 'color': const Color(0xFFAEC6CF), 'isTexture': false, 'isCustom': false},
      {'id': 'light_green', 'name': 'Light Green', 'color': const Color(0xFFC1E1C1), 'isTexture': false, 'isCustom': false},
      {'id': 'wooden_texture', 'name': 'Wooden Texture', 'color': const Color(0xFFDAB994), 'isTexture': true, 'isCustom': false, 'icon': Icons.texture_rounded},
      {'id': 'studio_background', 'name': 'Studio Background', 'color': const Color(0xFFF8FAFD), 'isTexture': true, 'isCustom': false, 'icon': Icons.light_mode_rounded},
      {'id': 'festive_background', 'name': 'Festive Background', 'color': const Color(0xFFFFDAA5), 'isTexture': true, 'isCustom': false, 'icon': Icons.celebration_rounded},
      {'id': 'custom', 'name': 'Custom Color', 'color': wizard.customColor, 'isTexture': false, 'isCustom': true, 'icon': Icons.colorize_rounded},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Top Preservation Assurance Card ───────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.turmeric.withOpacity(0.5), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.turmeric.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shield_rounded, color: AppTheme.turmericDark, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _localizedCopy(auth,
                          english: 'Original Craft Preserved 100%',
                          hindi: 'मूल शिल्प 100% सुरक्षित है',
                          marathi: 'मूळ हस्तकला १००% जतन केली आहे'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textCharcoal),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _localizedCopy(auth,
                          english: 'Only the background is changed. Product shape, color, and texture remain strictly untouched.',
                          hindi: 'केवल पृष्ठभूमि बदली जाती है। शिल्प का आकार, रंग और कारीगरी यथावत रहती है।',
                          marathi: 'फक्त पार्श्वभूमी बदलली जाते. उत्पादनाचा आकार, रंग व नक्षी तशीच राहते.'),
                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Studio Image Preview Canvas ────────────────────────────────────
        Container(
          width: double.infinity,
          height: 320,
          decoration: BoxDecoration(
            color: wizard.selectedBackgroundId == 'transparent' && wizard.hasRemovedBackground
                ? const Color(0xFFE5E7EB)
                : (wizard.hasRemovedBackground && wizard.currentBackgroundColor != Colors.transparent
                    ? wizard.currentBackgroundColor
                    : Colors.white),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderWarm, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              // Checkered background for transparency
              if (wizard.hasRemovedBackground && wizard.selectedBackgroundId == 'transparent' && !wizard.showOriginal)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: CustomPaint(painter: _CheckeredPainter()),
                  ),
                ),

              // Product Preview Image
              if (displayBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.memory(
                    displayBytes,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                )
              else
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image_outlined, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      const Text('No photo uploaded', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),

              // Loading overlay during initial background removal
              if (wizard.isRemovingBackground)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 38,
                            height: 38,
                            child: CircularProgressIndicator(color: AppTheme.terracotta, strokeWidth: 3.5),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _localizedCopy(auth,
                                english: 'Removing background...',
                                hindi: 'पृष्ठभूमि हटाई जा रही है...',
                                marathi: 'पार्श्वभूमी काढत आहे...'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textCharcoal),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _localizedCopy(auth,
                                english: 'Preserving handmade details',
                                hindi: 'कारीगरी के विवरण सुरक्षित हैं',
                                marathi: 'हस्तकलेचे तपशील जतन केले जात आहेत'),
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Non-blocking corner progress indicator during background composition
              if (wizard.isComposingBackground)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Applying...',
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),

              // Top Status Badge: Original vs Studio Custom
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: wizard.showOriginal ? AppTheme.turmeric : AppTheme.successGreen,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        wizard.showOriginal ? Icons.history_rounded : Icons.auto_awesome_rounded,
                        color: wizard.showOriginal ? AppTheme.turmeric : AppTheme.successGreen,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        wizard.showOriginal
                            ? _localizedCopy(auth, english: 'Original', hindi: 'मूल तस्वीर', marathi: 'मूळ फोटो')
                            : wizard.hasRemovedBackground
                                ? _localizedCopy(auth, english: 'Studio AI', hindi: 'स्टूडियो एआई', marathi: 'स्टुडिओ एआय')
                                : _localizedCopy(auth, english: 'Raw Upload', hindi: 'अपलोड किया', marathi: 'अपलोड केलेला'),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Right: Before / After Slider Tool button
              if (wizard.hasRemovedBackground && originalBytes != null && displayBytes != null)
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: InkWell(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _localizedCopy(auth,
                                          english: 'Before / After Comparison',
                                          hindi: 'पहले / बाद की तुलना',
                                          marathi: 'आधी / नंतर तुलना'),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () => Navigator.pop(context),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 320,
                                  child: ImageComparisonSlider(
                                    beforeImage: MemoryImage(originalBytes),
                                    afterImage: MemoryImage(displayBytes!),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _localizedCopy(auth,
                                      english: 'Drag the slider knob to compare original and edited craft.',
                                      hindi: 'मूल और संपादित शिल्प की तुलना के लिए स्लाइडर खींचें।',
                                      marathi: 'तुलना करण्यासाठी स्लाइडर डावी-उजवीकडे हलवा.'),
                                  style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.compare_rounded, color: Colors.white, size: 15),
                          SizedBox(width: 4),
                          Text('Before / After', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Studio Controls Toolbar: Undo / Redo / Reset / Original Toggle ─
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Original / Edited Toggle
              InkWell(
                onTap: wizard.hasRemovedBackground ? wizard.toggleShowOriginal : null,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        wizard.showOriginal ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        color: wizard.hasRemovedBackground ? AppTheme.terracotta : Colors.grey,
                        size: 22,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        wizard.showOriginal ? 'Show Edited' : 'View Original',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: wizard.hasRemovedBackground ? AppTheme.textCharcoal : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Undo
              InkWell(
                onTap: wizard.canUndo ? wizard.undo : null,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.undo_rounded, color: wizard.canUndo ? AppTheme.indigo : Colors.grey, size: 22),
                      const SizedBox(height: 3),
                      Text('Undo', style: TextStyle(fontSize: 11, color: wizard.canUndo ? AppTheme.textCharcoal : Colors.grey)),
                    ],
                  ),
                ),
              ),

              // Redo
              InkWell(
                onTap: wizard.canRedo ? wizard.redo : null,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.redo_rounded, color: wizard.canRedo ? AppTheme.indigo : Colors.grey, size: 22),
                      const SizedBox(height: 3),
                      Text('Redo', style: TextStyle(fontSize: 11, color: wizard.canRedo ? AppTheme.textCharcoal : Colors.grey)),
                    ],
                  ),
                ),
              ),

              // Reset
              InkWell(
                onTap: wizard.hasRemovedBackground ? wizard.resetStudio : null,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh_rounded, color: wizard.hasRemovedBackground ? Colors.orange.shade800 : Colors.grey, size: 22),
                      const SizedBox(height: 3),
                      Text('Reset', style: TextStyle(fontSize: 11, color: wizard.hasRemovedBackground ? AppTheme.textCharcoal : Colors.grey)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Remove Background Action (If not removed yet) ─────────────────
        if (!wizard.hasRemovedBackground)
          ElevatedButton.icon(
            icon: const Icon(Icons.auto_fix_high_rounded, size: 22),
            label: Text(
              _localizedCopy(auth,
                  english: 'Remove Background Automatically',
                  hindi: 'स्वचालित पृष्ठभूमि हटाएं',
                  marathi: 'आपोआप पार्श्वभूमी काढा'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.terracotta,
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 2,
            ),
            onPressed: wizard.isRemovingBackground
                ? null
                : () async {
                    await wizard.removeBackground();
                  },
          )
        else ...[
          // ── WhatsApp-like Horizontal Background Selector ──────────────────
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _localizedCopy(auth,
                        english: 'Choose Background Style',
                        hindi: 'पृष्ठभूमि का रंग / शैली चुनें',
                        marathi: 'पार्श्वभूमी रंग / शैली निवडा'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textCharcoal),
                  ),
                  Text(
                    'WhatsApp-like Customizer',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.terracottaDark),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Horizontal Scrollable Cards
              SizedBox(
                height: 102,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: backgroundOptions.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, idx) {
                    final opt = backgroundOptions[idx];
                    final optId = opt['id'] as String;
                    final isSelected = wizard.selectedBackgroundId == optId;
                    final isCustom = opt['isCustom'] == true;
                    final color = opt['color'] as Color;
                    final name = opt['name'] as String;
                    final icon = opt['icon'] as IconData?;

                    return GestureDetector(
                      onTap: () async {
                        if (isCustom) {
                          _showColorPickerDialog(context, wizard);
                        } else {
                          await wizard.selectBackground(optId);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: isCustom ? wizard.customColor : color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? AppTheme.terracotta : AppTheme.borderWarm,
                                width: isSelected ? 3.5 : 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected ? AppTheme.terracotta.withOpacity(0.3) : Colors.black.withOpacity(0.04),
                                  blurRadius: isSelected ? 8 : 4,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: optId == 'transparent'
                                ? ClipOval(
                                    child: CustomPaint(
                                      painter: _CheckeredPainter(),
                                      child: const Center(
                                        child: Icon(Icons.grid_4x4_rounded, color: AppTheme.textMuted, size: 24),
                                      ),
                                    ),
                                  )
                                : icon != null
                                    ? Center(
                                        child: Icon(
                                          icon,
                                          color: isCustom
                                              ? (wizard.customColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white)
                                              : (color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white),
                                          size: 24,
                                        ),
                                      )
                                    : (isSelected
                                        ? Center(
                                            child: Icon(
                                              Icons.check_rounded,
                                              color: color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white,
                                              size: 24,
                                            ),
                                          )
                                        : null),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 72,
                            child: Text(
                              name,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? AppTheme.terracottaDark : AppTheme.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],

        if (wizard.studioError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(wizard.studioError!, style: TextStyle(color: Colors.red.shade800, fontSize: 12)),
          ),
        ],

        const SizedBox(height: 20),

        // ── Primary Action: Save & Select Image for Product Listing ────────
        ElevatedButton.icon(
          icon: const Icon(Icons.check_circle_rounded, size: 22),
          label: Text(
            wizard.hasRemovedBackground
                ? _localizedCopy(auth,
                    english: 'Select Image & Continue to Voice',
                    hindi: 'तस्वीर चुनें और आवाज विवरण पर आगे बढ़ें',
                    marathi: 'फोटो निवडा आणि आवाज वर्णनाकडे जा')
                : _localizedCopy(auth,
                    english: 'Continue with Current Image',
                    hindi: 'मौजूदा तस्वीर के साथ आगे बढ़ें',
                    marathi: 'सध्याच्या फोटोसह पुढे जा'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.terracotta,
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 3,
          ),
          onPressed: (wizard.isRemovingBackground || wizard.isComposingBackground)
              ? null
              : () async {
                  if (wizard.hasRemovedBackground && wizard.currentStudioImageBase64 != null) {
                    await wizard.selectImageForListing(auth.authToken ?? '');
                  }
                  wizard.nextStep();
                },
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  void _showColorPickerDialog(BuildContext context, ProductWizardProvider wizard) {
    Color selectedTemp = wizard.customColor;
    final palette = [
      const Color(0xFFFFFFFF),
      const Color(0xFFFFFDD0),
      const Color(0xFFF5F5DC),
      const Color(0xFFE2E8F0),
      const Color(0xFFFFD1DC),
      const Color(0xFFAEC6CF),
      const Color(0xFFC1E1C1),
      const Color(0xFFFFF4E6),
      const Color(0xFFE0C9A6),
      const Color(0xFFD4A373),
      const Color(0xFFCCD5AE),
      const Color(0xFFE9EDC9),
      const Color(0xFFFAEDCD),
      const Color(0xFFDDA15E),
      const Color(0xFFBC6C25),
      const Color(0xFF264653),
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Custom Background Color', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: selectedTemp,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black26),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: palette.map((col) {
                  final isCurrent = selectedTemp.value == col.value;
                  return GestureDetector(
                    onTap: () {
                      setDialogState(() => selectedTemp = col);
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isCurrent ? AppTheme.terracotta : Colors.grey.shade400,
                          width: isCurrent ? 3 : 1.2,
                        ),
                      ),
                      child: isCurrent ? Icon(Icons.check, size: 20, color: col.computeLuminance() > 0.5 ? Colors.black : Colors.white) : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.terracotta),
              onPressed: () {
                Navigator.pop(ctx);
                wizard.selectBackground('custom', customColor: selectedTemp);
              },
              child: const Text('Apply Color', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }


  void _showCameraPermissionDialog(BuildContext context, String error) {
    showDialog(
      context: context,
      builder: (ctx) => Consumer<AuthProvider>(
        builder: (context, auth, _) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.camera_alt_outlined,
                  color: AppTheme.terracotta, size: 26),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  _localizedCopy(auth,
                      english: 'Camera permission required',
                      hindi: 'कैमरा अनुमति आवश्यक है',
                      marathi: 'कॅमेरा परवानगी आवश्यक'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(error,
                  style: const TextStyle(
                      fontSize: 13, height: 1.4, color: AppTheme.textCharcoal)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.turmericLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.turmeric.withOpacity(0.4)),
                ),
                child: Text(
                  _localizedCopy(auth,
                      english:
                          'You can choose a photo from your gallery or start with one of the sample crafts below.',
                      hindi:
                          'आप गैलरी से तस्वीर चुन सकते हैं या नीचे दिए गए नमूना शिल्प से शुरू कर सकते हैं.',
                      marathi:
                          'तुम्ही गॅलरीतून फोटो निवडू शकता किंवा खालील नमुना हस्तकलेपासून सुरुवात करू शकता.'),
                  style: TextStyle(fontSize: 12, color: AppTheme.textCharcoal),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.terracotta,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                  _localizedCopy(auth,
                      english: 'OK', hindi: 'ठीक है', marathi: 'ठीक आहे'),
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  void _showGalleryPermissionDialog(BuildContext context, String error) {
    showDialog(
      context: context,
      builder: (ctx) => Consumer<AuthProvider>(
        builder: (context, auth, _) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.photo_library_outlined,
                  color: AppTheme.terracotta, size: 26),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  _localizedCopy(auth,
                      english: 'Photo gallery unavailable',
                      hindi: 'गैलरी अनुमति आवश्यक है',
                      marathi: 'फोटो गॅलरी उपलब्ध नाही'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(error,
                  style: const TextStyle(
                      fontSize: 13, height: 1.4, color: AppTheme.textCharcoal)),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.terracotta,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                  _localizedCopy(auth,
                      english: 'OK', hindi: 'ठीक है', marathi: 'ठीक आहे'),
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  void _showRegenerateConfirmDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_localizedCopy(auth,
            english: 'Regenerate image options?',
            hindi: 'तस्वीर के विकल्प फिर से बनाएं?',
            marathi: 'प्रतिमेचे पर्याय पुन्हा तयार करायचे?')),
        content: Text(_localizedCopy(auth,
            english:
                'This will replace the current options and process the photo again.',
            hindi:
                'इससे मौजूदा विकल्प बदल जाएंगे और तस्वीर फिर से प्रोसेस होगी.',
            marathi:
                'यामुळे सध्याचे पर्याय बदलतील आणि फोटो पुन्हा प्रक्रिया होईल.')),
        actions: [
          TextButton(
            child: Text(_localizedCopy(auth,
                english: 'Cancel', hindi: 'रद्द करें', marathi: 'रद्द करा')),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.terracotta),
            child: Text(_localizedCopy(auth,
                english: 'Regenerate',
                hindi: 'फिर से बनाएं',
                marathi: 'पुन्हा तयार करा')),
            onPressed: () {
              Navigator.pop(ctx);
              wizard.processPhotoInAIStudio(
                  token: auth.authToken ?? '', forceRegenerate: true);
            },
          ),
        ],
      ),
    );
  }

  void _showImagePreviewDialog(
      BuildContext context, Map<String, dynamic> variation) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final titleMr = variation['title_mr'] ?? variation['title'] ?? 'पर्याय';
    final titleHi = variation['title_hi'] ?? variation['title_mr'] ?? variation['title'] ?? 'विकल्प';
    final titleEn = variation['title'] ?? '';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              child: SizedBox(
                height: 320,
                width: double.infinity,
                child: _buildVariationThumbnail(variation),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    auth.selectedLanguage == 'en'
                        ? titleEn
                        : (auth.selectedLanguage == 'hi' ? titleHi : titleMr),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppTheme.textCharcoal),
                    textAlign: TextAlign.center,
                  ),
                  if (titleEn.isNotEmpty)
                    Text(
                      titleEn,
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.terracotta),
                    child: Text(_localizedCopy(auth,
                        english: 'Close',
                        hindi: 'बंद करें',
                        marathi: 'बंद करा')),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVariationThumbnail(dynamic variation) {
    String url = '';
    if (variation is Map) {
      final dataUri = variation['data_uri'] as String? ?? '';
      final imageUrl = variation['image_url'] as String? ?? '';
      url = dataUri.isNotEmpty ? dataUri : imageUrl;
    } else if (variation is String) {
      url = variation;
    }

    if (url.startsWith('data:image')) {
      try {
        final base64String = url.split(',').last;
        final bytes = base64Decode(base64String);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => Container(
            color: AppTheme.backgroundSand,
            child: const Icon(Icons.broken_image, color: AppTheme.textMuted),
          ),
        );
      } catch (_) {}
    } else if (url.startsWith('http')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, stack) =>
            const Icon(Icons.broken_image, color: AppTheme.textMuted),
      );
    }
    return Container(
      color: AppTheme.backgroundSand,
      child: const Icon(Icons.image, color: AppTheme.textMuted),
    );
  }

  // ─── Step 3: Regional-Language Voice Cataloging ───────────────────────────
  Widget _buildVoiceStep(
      ProductWizardProvider wizard, AppLocalizations l10n, AuthProvider auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Screen Header: Describe Your Product
        Text(
          _localizedCopy(
            auth,
            english: 'Describe Your Product',
            hindi: 'अपने उत्पाद का विवरण दें',
            marathi: 'तुमच्या उत्पादनाचे वर्णन करा',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppTheme.terracotta,
          ),
        ),
        const SizedBox(height: 14),

        // Permanent 12 Regional Language Selector
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: DropdownButton<String>(
            underline: const SizedBox.shrink(),
            isExpanded: false,
            value: _regionalVoiceLanguages.any((lang) => lang['code'] == wizard.voiceLanguage)
                ? wizard.voiceLanguage
                : 'hi',
            items: _regionalVoiceLanguages
                .map((lang) => DropdownMenuItem<String>(
                      value: lang['code']!,
                      child: Text(
                        lang['name']!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textCharcoal,
                        ),
                      ),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) wizard.setVoiceLanguage(value);
            },
          ),
        ),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () async {
            if (wizard.isRecording) {
              await wizard.stopSpeechRecognition();
              if (wizard.voiceTranscript.trim().isNotEmpty) {
                await wizard.processVoiceNote(auth.selectedLanguage,
                    token: auth.authToken ?? '');
              }
            } else {
              await wizard.startSpeechRecognition(
                onFinalSpeech: (transcript) async {
                  if (transcript.trim().isNotEmpty && !wizard.isProcessingAI) {
                    await wizard.processVoiceNote(auth.selectedLanguage,
                        token: auth.authToken ?? '');
                  }
                },
              );
            }
          },
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: wizard.isRecording ? Colors.red : AppTheme.terracotta,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (wizard.isRecording ? Colors.red : AppTheme.terracotta)
                      .withOpacity(0.35),
                  blurRadius: 24,
                  spreadRadius: 6,
                )
              ],
            ),
            child: Icon(
              wizard.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
              size: 54,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          wizard.isRecording
              ? _localizedCopy(auth,
                  english: 'Keep speaking… listening',
                  hindi: 'बोलते रहें... (सुन रहे हैं)',
                  marathi: 'बोलत रहा... (ऐकत आहोत)')
              : (wizard.voiceTranscript.isEmpty
                  ? l10n.translate('startRecording')
                  : _localizedCopy(auth,
                      english: 'Record again',
                      hindi: 'फिर से रिकॉर्ड करें',
                      marathi: 'पुन्हा रेकॉर्ड करा')),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: wizard.isRecording ? Colors.red : AppTheme.textCharcoal,
          ),
        ),
        const SizedBox(height: 20),

        if (wizard.speechError != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              border: Border.all(color: Colors.red.shade200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(wizard.speechError!,
                      style: TextStyle(color: Colors.red.shade800)),
                ),
                if (wizard.voiceTranscript.trim().isNotEmpty)
                  TextButton(
                    onPressed: wizard.isProcessingAI
                        ? null
                        : () => wizard.processVoiceNote(
                              auth.selectedLanguage,
                              token: auth.authToken ?? '',
                            ),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (wizard.isProcessingAI)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                const CircularProgressIndicator(
                    color: AppTheme.terracotta, strokeWidth: 3.5),
                const SizedBox(height: 16),
                Text(
                  _localizedCopy(auth,
                      english:
                          'Understanding your voice and preparing translations…',
                      hindi:
                          'आवाज से कैटलॉग तैयार हो रहा है और अनुवाद किया जा रहा है...',
                      marathi:
                          'आवाज समजून घेत आहे आणि १२ भाषांमध्ये अनुवाद करत आहे...'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else if (wizard.voiceTranscript.isNotEmpty) ...[
          // ─── 1. Spoken Transcript Card with Edit Button ──────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.record_voice_over_rounded,
                              color: AppTheme.terracotta, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _localizedCopy(auth,
                                  english: 'Your original voice note',
                                  hindi: 'आपका बोला गया विवरण',
                                  marathi: 'तुमचा मूळ आवाज'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.terracotta),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: _localizedCopy(auth,
                              english: 'Listen',
                              hindi: 'सुनें',
                              marathi: 'ऐका'),
                          icon: const Icon(Icons.volume_up_rounded,
                              color: AppTheme.indigo),
                          onPressed: () {
                            VoiceGuidanceService.speakPrompt(
                                context, wizard.voiceTranscript);
                          },
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.edit_rounded,
                              size: 16, color: AppTheme.terracotta),
                          label: Text(
                            _localizedCopy(auth,
                                english: 'Edit transcript',
                                hindi: 'सुधारें',
                                marathi: 'दुरुस्त करा'),
                            style: const TextStyle(
                                color: AppTheme.terracotta,
                                fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            _showEditTranscriptDialog(context, wizard, auth);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  "\"${wizard.voiceTranscript}\"",
                  style: const TextStyle(
                      fontSize: 15,
                      fontStyle: FontStyle.italic,
                      color: AppTheme.textCharcoal),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localizedCopy(auth,
                      english: 'English product description',
                      hindi: 'उत्पाद का अंग्रेज़ी विवरण',
                      marathi: 'उत्पादनाचे इंग्रजी वर्णन'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textCharcoal),
                ),
                if (wizard.descriptionNeedsReview) ...[
                  const SizedBox(height: 6),
                  Text(
                    _localizedCopy(auth,
                        english: 'Please review this translation carefully.',
                        hindi: 'कृपया इस अनुवाद की सावधानीपूर्वक समीक्षा करें।',
                        marathi: 'कृपया या भाषांतराची काळजीपूर्वक खात्री करा.'),
                    style: const TextStyle(color: Colors.deepOrange),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: _englishDescriptionCtrl,
                  focusNode: _englishDescriptionFocus,
                  minLines: 3,
                  maxLines: 6,
                  onChanged: wizard.updateEnglishDescription,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    hintText: _localizedCopy(auth,
                        english: 'Review and edit the English description',
                        hindi: 'अंग्रेज़ी विवरण देखें व संपादित करें',
                        marathi: 'इंग्रजी वर्णन तपासा व संपादित करा'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                        label: Text(
                          _localizedCopy(auth,
                              english: 'Approve',
                              hindi: 'स्वीकार करें',
                              marathi: 'मंजूर करा'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: wizard.englishDescriptionConfirmed
                              ? Colors.green.shade700
                              : Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () async {
                          wizard.setDescriptionApproved(true);
                          wizard.confirmEnglishDescription(true);
                          final saved = await wizard.saveAsDraft(auth.authToken ?? '');
                          if (!mounted) return;
                          wizard.nextStep();
                          if (auth.authToken != null && auth.authToken!.isNotEmpty) {
                            wizard.loadPricingRecommendation(token: auth.authToken!);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.replay_rounded, size: 20),
                        label: Text(
                          _localizedCopy(auth,
                              english: 'Reject & Rewrite',
                              hindi: 'अस्वीकार व पुनः लिखें',
                              marathi: 'नाकारा व पुन्हा लिहा'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade400, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () async {
                          wizard.setDescriptionApproved(false);
                          await wizard.processVoiceNote(
                            auth.selectedLanguage,
                            token: auth.authToken ?? '',
                          );
                          _englishDescriptionCtrl.text = wizard.descriptionEn;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(_localizedCopy(auth,
                                  english: 'Description regenerated from voice.',
                                  hindi: 'आवाज से विवरण पुनः तैयार किया गया।',
                                  marathi: 'आवाजावरून वर्णन पुन्हा तयार केले.')),
                              backgroundColor: Colors.orange.shade800,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: wizard.englishDescriptionConfirmed,
                  onChanged: (value) =>
                      wizard.confirmEnglishDescription(value ?? false),
                  title: Text(_localizedCopy(auth,
                      english: 'I confirm this English description is accurate.',
                      hindi: 'मैं पुष्टि करता/करती हूँ कि यह अंग्रेज़ी विवरण सही है।',
                      marathi: 'मी खात्री करतो/करते की हे इंग्रजी वर्णन योग्य आहे.')),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── 2. Missing Specifications Alert (Rule 8: Never invent) ──────
          if (wizard.missingFields.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.turmericLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.turmeric, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: AppTheme.turmericDark, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        _localizedCopy(auth,
                            english: 'More product details needed',
                            hindi: 'आवश्यक विवरण बाकी है',
                            marathi: 'अपूर्ण माहिती'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.turmericDark,
                            fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    wizard.missingInfoPrompt ??
                        _localizedCopy(auth,
                            english:
                                'Please tell us which materials and techniques you used to make this craft.',
                            hindi:
                                'कृपया इस शिल्प में प्रयुक्त सामग्री और तकनीक बताएं।',
                            marathi:
                                'कृपया हे शिल्प बनवण्यासाठी वापरलेले साहित्य व पद्धत सांगा.'),
                    style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textCharcoal,
                        height: 1.3),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(_localizedCopy(auth,
                            english: 'Add details',
                            hindi: 'विवरण जोड़ें',
                            marathi: 'माहिती जोडा')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.turmericDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                        onPressed: () {
                          _showAddMissingInfoDialog(context, wizard, auth);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ─── 3. Professional Structured Product Listing Card ────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        auth.selectedLanguage == 'en' || wizard.titleHi.isEmpty
                            ? wizard.titleEn
                            : wizard.titleHi,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textCharcoal),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_note_rounded,
                          color: AppTheme.terracotta),
                      onPressed: () => _showEditListingDialog(context, wizard),
                    ),
                  ],
                ),
                Text(
                  wizard.titleEn,
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                      fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 12),

                // Short summary description
                if (wizard.shortDescriptionHi.isNotEmpty ||
                    wizard.shortDescriptionEn.isNotEmpty) ...[
                  Text(
                    wizard.shortDescriptionHi.isNotEmpty
                        ? wizard.shortDescriptionHi
                        : wizard.shortDescriptionEn,
                    style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textCharcoal,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                ],

                // Specifications chips
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildSpecChip(
                      icon: Icons.category_rounded,
                      label: _categoryLabel(wizard),
                      color: AppTheme.terracottaLight,
                      textColor: AppTheme.terracotta,
                    ),
                    _buildSpecChip(
                      icon: Icons.layers_rounded,
                      label: wizard.material.isNotEmpty
                          ? wizard.material
                          : _localizedCopy(auth,
                              english: 'Material missing',
                              hindi: 'सामग्री बाकी',
                              marathi: 'साहित्य बाकी'),
                      color: wizard.material.isNotEmpty
                          ? Colors.blue.shade50
                          : Colors.red.shade50,
                      textColor: wizard.material.isNotEmpty
                          ? Colors.blue.shade800
                          : Colors.red.shade800,
                    ),
                    _buildSpecChip(
                      icon: Icons.brush_rounded,
                      label: wizard.technique.isNotEmpty
                          ? wizard.technique
                          : _localizedCopy(auth,
                              english: 'Technique missing',
                              hindi: 'तकनीक बाकी',
                              marathi: 'पद्धत बाकी'),
                      color: wizard.technique.isNotEmpty
                          ? Colors.green.shade50
                          : Colors.orange.shade50,
                      textColor: wizard.technique.isNotEmpty
                          ? Colors.green.shade800
                          : Colors.orange.shade800,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 12-Language translations badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.purple.shade200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.translate_rounded,
                          size: 16, color: Colors.purple.shade700),
                      const SizedBox(width: 6),
                      Text(
                        _localizedCopy(auth,
                            english:
                                'Translations ready in 12 Indian languages',
                            hindi: '12 भारतीय भाषाओं में अनुवाद तैयार है',
                            marathi: '१२ भारतीय भाषांमध्ये अनुवाद तयार आहे'),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple.shade800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ─── 4. Read Aloud Button (TTS in Artisan's Preferred Language) ──
          ElevatedButton.icon(
            icon: const Icon(Icons.volume_up_rounded, size: 24),
            label: Text(
              _localizedCopy(auth,
                  english: 'Listen to the full product details',
                  hindi: 'पूरी जानकारी सुनें',
                  marathi: 'संपूर्ण माहिती मोठ्याने ऐका'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.indigo,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              final spokenText =
                  wizard.getListingSummaryForSpeech(auth.selectedLanguage);
              VoiceGuidanceService.speakPrompt(context, spokenText);
            },
          ),
          const SizedBox(height: 12),

          // ─── 5. Actions: Save as Draft, Preview, Continue to Image Studio ─
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(
                    wizard.isDraftSaved
                        ? Icons.check_circle_rounded
                        : Icons.save_as_rounded,
                    color: wizard.isDraftSaved
                        ? Colors.green
                        : AppTheme.terracotta,
                  ),
                  label: Text(
                    wizard.isDraftSaved
                        ? _localizedCopy(auth,
                            english: 'Draft saved',
                            hindi: 'ड्राफ्ट सहेजा',
                            marathi: 'मसुदा जतन केला')
                        : _localizedCopy(auth,
                            english: 'Save draft',
                            hindi: 'ड्राफ्ट सहेजें',
                            marathi: 'मसुदा जतन करा'),
                    style: TextStyle(
                      color: wizard.isDraftSaved
                          ? Colors.green
                          : AppTheme.terracotta,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () async {
                    final saved =
                        await wizard.saveAsDraft(auth.authToken ?? '');
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          !saved
                              ? _localizedCopy(auth,
                                  english:
                                      'Confirm the English description before saving this draft.',
                                  hindi:
                                      'ड्राफ्ट सहेजने से पहले अंग्रेज़ी विवरण की पुष्टि करें।',
                                  marathi:
                                      'मसुदा जतन करण्यापूर्वी इंग्रजी वर्णनाची पुष्टी करा.')
                              : _localizedCopy(auth,
                                  english: 'Product draft saved successfully.',
                                  hindi:
                                      'उत्पाद ड्राफ्ट सफलतापूर्वक सहेजा गया!',
                                  marathi:
                                      'उत्पादनाचा मसुदा यशस्वीपणे जतन केला!'),
                        ),
                        backgroundColor:
                            saved ? AppTheme.terracotta : Colors.red.shade700,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.remove_red_eye_rounded,
                      color: AppTheme.indigo),
                  label: Text(
                    _localizedCopy(auth,
                        english: 'Preview',
                        hindi: 'पूर्वावलोकन',
                        marathi: 'पूर्वावलोकन'),
                    style: const TextStyle(
                        color: AppTheme.indigo, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _showPreviewDialog(context, wizard, auth),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

        // ─── Prominent Approve or Reject / Rewrite Description Buttons ────
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_rounded, size: 22),
                label: Text(
                  _localizedCopy(
                    auth,
                    english: 'Approve Description',
                    hindi: 'विवरण स्वीकृत करें',
                    marathi: 'वर्णन मंजूर करा',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.terracotta,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                ),
                onPressed: () async {
                  if (wizard.titleEn.trim().length < 2 ||
                      wizard.descriptionEn.trim().length < 5 ||
                      wizard.categorySlug.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Please verify product name, description, and category before continuing.'),
                      backgroundColor: Colors.red,
                    ));
                    return;
                  }
                  wizard.setDescriptionApproved(true);
                  wizard.confirmEnglishDescription(true);
                  final saved = await wizard.saveAsDraft(auth.authToken ?? '');
                  if (!mounted) return;
                  if (!saved) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(wizard.publishError ?? 'Product details could not be saved.'),
                      backgroundColor: Colors.red,
                    ));
                    return;
                  }
                  wizard.nextStep();
                  if (auth.authToken != null && auth.authToken!.isNotEmpty) {
                    wizard.loadPricingRecommendation(token: auth.authToken!);
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 20, color: Colors.deepOrange),
                label: Text(
                  _localizedCopy(
                    auth,
                    english: 'Reject / Rewrite',
                    hindi: 'अस्वीकार / पुनः लिखें',
                    marathi: 'नाकारा / पुन्हा लिहा',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.deepOrange),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.deepOrange, width: 1.6),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: wizard.isProcessingAI
                    ? null
                    : () async {
                        // Reject and trigger the multi-agent AI workflow to rewrite description
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(_localizedCopy(
                            auth,
                            english: 'Rewriting description from your voice recording...',
                            hindi: 'आवाज से विवरण फिर से लिखा जा रहा है...',
                            marathi: 'आवाज रेकॉर्डिंगवरून पुन्हा वर्णन लिहीत आहे...',
                          )),
                          duration: const Duration(seconds: 2),
                        ));
                        await wizard.processVoiceNote(
                          auth.selectedLanguage,
                          token: auth.authToken ?? '',
                          clarification: 'Rewrite the description more accurately and engagingly, adhering strictly to the facts mentioned in the spoken recording.',
                        );
                      },
              ),
            ),
          ],
        ),
        const SizedBox(height: 80),
        ] else ...[
          // Manual entry is available when device speech recognition is absent.
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Enter description by typing'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
            onPressed: () => _showManualTranscriptDialog(context, wizard, auth),
          ),
        ],
      ],
    );
  }

  void _showManualTranscriptDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter product description'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
              border: OutlineInputBorder(), hintText: 'Describe your product'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              wizard.setVoiceLanguage(auth.selectedLanguage);
              wizard.updateVoiceTranscript(text);
              Navigator.pop(ctx);
              await wizard.processVoiceNote(auth.selectedLanguage,
                  token: auth.authToken ?? '');
            },
            child: const Text('Translate'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Widget _buildSpecChip({
    required IconData icon,
    required String label,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }

  void _showEditTranscriptDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    final controller = TextEditingController(text: wizard.voiceTranscript);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_localizedCopy(auth,
            english: 'Edit transcript',
            hindi: 'विवरण सुधारें',
            marathi: 'मजकूर दुरुस्त करा')),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            border: OutlineInputBorder(),
            hintText: _localizedCopy(auth,
                english: 'Edit the transcript here…',
                hindi: 'सुधारा गया विवरण यहाँ लिखें…',
                marathi: 'दुरुस्त केलेला मजकूर येथे लिहा…'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_localizedCopy(auth,
                english: 'Cancel', hindi: 'रद्द करें', marathi: 'रद्द करा')),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.terracotta),
            onPressed: () async {
              Navigator.pop(ctx);
              wizard.updateVoiceTranscript(controller.text);
              await wizard.processVoiceNote(auth.selectedLanguage,
                  token: auth.authToken ?? '');
            },
            child: Text(_localizedCopy(auth,
                english: 'Save and process again',
                hindi: 'सहेजें और फिर से जाँचें',
                marathi: 'जतन करा व पुन्हा तपासा')),
          ),
        ],
      ),
    );
  }

  void _showAddMissingInfoDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    final matCtrl = TextEditingController(text: wizard.material);
    final techCtrl = TextEditingController(text: wizard.technique);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_localizedCopy(auth,
            english: 'Add material and technique',
            hindi: 'सामग्री और तकनीक जोड़ें',
            marathi: 'साहित्य व पद्धत जोडा')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: matCtrl,
              decoration: InputDecoration(
                labelText: _localizedCopy(auth,
                    english: 'Material used',
                    hindi: 'सामग्री',
                    marathi: 'वापरलेले साहित्य'),
                hintText: _localizedCopy(auth,
                    english: 'For example: natural clay, cotton, wood',
                    hindi: 'उदा. प्राकृतिक मिट्टी, कपास, लकड़ी',
                    marathi: 'उदा. नैसर्गिक माती, कापूस, लाकूड'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: techCtrl,
              decoration: InputDecoration(
                labelText: _localizedCopy(auth,
                    english: 'Technique', hindi: 'तकनीक', marathi: 'कला पद्धत'),
                hintText: _localizedCopy(auth,
                    english: 'For example: wheel-thrown, hand-painted',
                    hindi: 'उदा. चाक पर बनाया, हाथ से चित्रित',
                    marathi: 'उदा. चाकावर घडवलेले, हाताने रंगवलेले'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_localizedCopy(auth,
                english: 'Cancel', hindi: 'रद्द करें', marathi: 'रद्द करा')),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.terracotta),
            onPressed: () async {
              Navigator.pop(ctx);
              final clarification = _localizedCopy(
                auth,
                english:
                    'Material: ${matCtrl.text.trim()}, technique: ${techCtrl.text.trim()}',
                hindi:
                    'सामग्री: ${matCtrl.text.trim()}, तकनीक: ${techCtrl.text.trim()}',
                marathi:
                    'साहित्य: ${matCtrl.text.trim()}, पद्धत: ${techCtrl.text.trim()}',
              );
              await wizard.processVoiceNote(auth.selectedLanguage,
                  token: auth.authToken ?? '', clarification: clarification);
            },
            child: Text(_localizedCopy(auth,
                english: 'Done', hindi: 'पूरा करें', marathi: 'पूर्ण करा')),
          ),
        ],
      ),
    );
  }

  void _showEditListingDialog(
      BuildContext context, ProductWizardProvider wizard) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final titleCtrl = TextEditingController(text: wizard.titleEn);
    final descriptionCtrl = TextEditingController(text: wizard.descriptionEn);
    final matCtrl = TextEditingController(text: wizard.material);
    final dimensionsCtrl = TextEditingController(text: wizard.dimensions);
    final weightCtrl =
        TextEditingController(text: wizard.weightGrams?.toString() ?? '');
    final detailsCtrl = TextEditingController(text: wizard.additionalDetails);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_localizedCopy(auth,
            english: 'Edit product details',
            hindi: 'उत्पाद विवरण संपादित करें',
            marathi: 'उत्पादन माहिती संपादित करा')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                    labelText: 'Product name *', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descriptionCtrl,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                    labelText: 'Product description *',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: matCtrl,
                decoration: const InputDecoration(
                    labelText: 'Material', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dimensionsCtrl,
                decoration: const InputDecoration(
                    labelText: 'Dimensions (e.g. 20 × 12 cm)',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: weightCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Weight in grams', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: detailsCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                    labelText: 'Other product details',
                    border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_localizedCopy(auth,
                  english: 'Cancel', hindi: 'रद्द करें', marathi: 'रद्द करा'))),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.terracotta),
            onPressed: () {
              final weight = double.tryParse(weightCtrl.text.trim());
              if (weightCtrl.text.trim().isNotEmpty &&
                  (weight == null || weight < 0)) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Enter a valid non-negative weight in grams.'),
                ));
                return;
              }
              wizard.updateField(
                titleEn: titleCtrl.text.trim(),
                material: matCtrl.text.trim(),
                dimensions: dimensionsCtrl.text.trim(),
                weightGrams: weight,
                additionalDetails: detailsCtrl.text.trim(),
              );
              wizard.updateEnglishDescription(descriptionCtrl.text.trim());
              Navigator.pop(ctx);
            },
            child: Text(_localizedCopy(auth,
                english: 'Save', hindi: 'सहेजें', marathi: 'जतन करा')),
          ),
        ],
      ),
    );
  }

  void _showPreviewDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _localizedCopy(auth,
                          english: 'Product preview',
                          hindi: 'उत्पाद पूर्वावलोकन',
                          marathi: 'उत्पादन पूर्वावलोकन'),
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.terracotta),
                    ),
                    IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const Divider(),
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderWarm),
                  ),
                  child: const Center(
                    child: Icon(Icons.palette_rounded,
                        size: 70, color: AppTheme.terracotta),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  auth.selectedLanguage == 'en' || wizard.titleHi.isEmpty
                      ? wizard.titleEn
                      : wizard.titleHi,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(wizard.titleEn,
                    style: const TextStyle(
                        fontSize: 13, color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Text(
                  auth.selectedLanguage != 'en' &&
                          wizard.descriptionHi.isNotEmpty
                      ? wizard.descriptionHi
                      : wizard.descriptionEn,
                  style: const TextStyle(
                      fontSize: 14, color: AppTheme.textCharcoal, height: 1.3),
                ),
                const SizedBox(height: 12),
                Text(
                    '${_localizedCopy(auth, english: 'Material', hindi: 'सामग्री', marathi: 'साहित्य')}: ${wizard.material.isNotEmpty ? wizard.material : _localizedCopy(auth, english: 'Not provided', hindi: 'उपलब्ध नहीं', marathi: 'उपलब्ध नाही')}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                    '${_localizedCopy(auth, english: 'Technique', hindi: 'तकनीक', marathi: 'पद्धत')}: ${wizard.technique.isNotEmpty ? wizard.technique : _localizedCopy(auth, english: 'Not provided', hindi: 'उपलब्ध नहीं', marathi: 'उपलब्ध नाही')}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.terracotta),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(_localizedCopy(auth,
                        english: 'Done', hindi: 'ठीक है', marathi: 'ठीक आहे')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Step 4: Intelligent Pricing Assistant ────────────────────────────────
  Widget _buildPricingStep(
      ProductWizardProvider wizard, AppLocalizations l10n, AuthProvider auth) {
    wizard.ensureFairPricingInitialized();
    final isMr = auth.selectedLanguage == 'mr';
    final isHi = auth.selectedLanguage == 'hi';
    final isEnglish = auth.selectedLanguage == 'en';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wizard.isPricingLoading) ...[
          const LinearProgressIndicator(color: AppTheme.terracotta),
          const SizedBox(height: 12),
        ],
        if (wizard.pricingError != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              border: Border.all(color: Colors.amber.shade700),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(wizard.pricingError!,
                    style: TextStyle(color: Colors.brown.shade900)),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: wizard.isPricingLoading
                      ? null
                      : () => wizard.loadPricingRecommendation(
                          token: auth.authToken ?? ''),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Refresh storefront comparisons'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        // ── 1. Verification Status & Estimate Disclosure Banner ───────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: wizard.isVerifiedMarketPrice
                ? Colors.green.shade50
                : Colors.amber.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: wizard.isVerifiedMarketPrice
                  ? Colors.green.shade600
                  : Colors.amber.shade700,
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                wizard.isVerifiedMarketPrice
                    ? Icons.verified_rounded
                    : Icons.info_outline_rounded,
                color: wizard.isVerifiedMarketPrice
                    ? Colors.green.shade700
                    : Colors.amber.shade900,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wizard.isVerifiedMarketPrice
                          ? (isMr
                              ? "स्टोअरवरील प्रकाशित उत्पादनांची तुलना"
                              : (isHi
                                  ? "स्टोर पर प्रकाशित उत्पादों की तुलना"
                                  : "Published storefront comparisons"))
                          : (isMr
                              ? "पुरेशी तुलनात्मक माहिती नाही"
                              : (isHi
                                  ? "पर्याप्त तुलनात्मक जानकारी नहीं"
                                  : "Insufficient comparable evidence")),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: wizard.isVerifiedMarketPrice
                            ? Colors.green.shade900
                            : Colors.amber.shade900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      wizard.isVerifiedMarketPrice
                          ? "${wizard.pricingSources.isNotEmpty ? wizard.pricingSources.length : wizard.comparableProducts.length} verified marketplace comparisons evaluated. This suggestion is advisory; you choose the final price."
                          : "No matching published listings were found. There is no market-based suggestion; you can still enter your own price.",
                      style: TextStyle(
                        fontSize: 12,
                        color: wizard.isVerifiedMarketPrice
                            ? Colors.green.shade900
                            : Colors.amber.shade900,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── 2. Spoken Audio Explanation Card ─────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.turmericLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.turmeric, width: 1.5),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: isEnglish
                    ? 'Listen to pricing details'
                    : (isMr ? "किंमतीचा तपशील ऐका" : "मूल्य विवरण सुनें"),
                icon: const Icon(Icons.volume_up_rounded,
                    color: AppTheme.turmericDark, size: 28),
                onPressed: () {
                  VoiceGuidanceService.speakPrompt(
                    context,
                    wizard.priceExplanation.isNotEmpty
                        ? wizard.priceExplanation
                        : 'No price recommendation has been loaded yet.',
                  );
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  wizard.priceExplanation.isNotEmpty
                      ? wizard.priceExplanation
                      : 'No price recommendation has been loaded yet.',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textCharcoal,
                      height: 1.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (wizard.previousPricingRecommendation != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.indigoLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.indigo.withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recommendation recheck',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                          'Before: ${wizard.previousPricingRecommendation!['suggested_price'] == null ? 'No suggestion' : '${wizard.currency} ${(wizard.previousPricingRecommendation!['suggested_price'] as num).toStringAsFixed(0)}'}'),
                    ),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          'Now: ${wizard.hasSuggestedPrice ? '${wizard.currency} ${wizard.suggestedPrice.toStringAsFixed(0)}' : 'No suggestion'}'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(wizard.previousPricingRecommendation!['suggested_price'] ==
                        wizard.suggestedPrice
                    ? 'The refreshed storefront evidence produced the same recommendation.'
                    : wizard.priceExplanation),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── 3. Itemized Cost Breakdown Card ──────────────────────────────────
        if (wizard.hasArtisanCostInputs)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.receipt_long_rounded,
                            color: AppTheme.terracotta, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          isMr
                              ? "खर्चाचा पारदर्शक तपशील"
                              : (isHi
                                  ? "पारदर्शी लागत विवरण"
                                  : "Cost Breakdown"),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppTheme.terracotta),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.tune_rounded,
                          size: 16, color: AppTheme.terracotta),
                      label: Text(
                        isEnglish
                            ? 'Edit costs'
                            : (isMr ? "खर्च बदला" : "संपादित करें"),
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.terracotta),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.terracotta),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () =>
                          _showEditCostsDialog(context, wizard, auth),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                _buildCostRow(isEnglish ? 'Raw materials' : "कच्चा माल",
                    "₹ ${wizard.materialCost.toStringAsFixed(0)}"),
                _buildCostRow(
                  isEnglish
                      ? 'Artisan labor (${wizard.laborHours} hours @ ₹${wizard.hourlyRate.toStringAsFixed(0)}/hour)'
                      : isMr
                          ? "कारागीर श्रम (${wizard.laborHours} तास @ ₹${wizard.hourlyRate.toStringAsFixed(0)}/तास)"
                          : "श्रम (${wizard.laborHours} घंटे @ ₹${wizard.hourlyRate.toStringAsFixed(0)}/घं)",
                  "₹ ${(wizard.laborHours * wizard.hourlyRate).toStringAsFixed(0)}",
                ),
                _buildCostRow(
                    isEnglish
                        ? 'Packaging'
                        : (isMr ? "पॅकेजिंग साहित्य" : "पैकेजिंग सामग्री"),
                    "₹ ${wizard.packagingCost.toStringAsFixed(0)}"),
                _buildCostRow(
                    isEnglish
                        ? 'Shipping and delivery'
                        : (isMr ? "वाहतूक / कुरिअर" : "परिवहन / डिलीवरी"),
                    "₹ ${wizard.shippingCost.toStringAsFixed(0)}"),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_rounded,
                    color: AppTheme.terracotta),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(
                  _localizedCopy(auth,
                      english:
                          'No costs have been supplied. Pricing uses live market benchmarks.',
                      hindi:
                          'कोई लागत दर्ज नहीं की गई है। मूल्य निर्धारण बाज़ार संदर्भ पर आधारित है।',
                      marathi:
                          'कोणताही खर्च भरलेला नाही. किंमत बाजार संदर्भानुसार काढली आहे.'),
                )),
                OutlinedButton(
                  onPressed: () => _showEditCostsDialog(context, wizard, auth),
                  child: Text(_localizedCopy(auth,
                      english: 'Add costs',
                      hindi: 'लागत जोड़ें',
                      marathi: 'खर्च जोडा')),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),

        // ── 4. Three Distinct Fair Price Tiers ──────────────────────────────
        Text(
          isEnglish
              ? 'Choose a fair price tier:'
              : (isMr ? "योग्य किंमत निवडा:" : "उचित मूल्य विकल्प चुनें:"),
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.textCharcoal),
        ),
        const SizedBox(height: 12),

        // 1. Cost Floor Card (Guaranteed never to sell at a loss)
        _buildPriceCard(
          title: l10n.translate('costFloor'),
          subtitle: l10n.translate('costFloorSub'),
          price: wizard.costFloor > 0 ? wizard.costFloor : (wizard.suggestedPrice * 0.75).roundToDouble(),
          isSelected: wizard.acceptedPrice == (wizard.costFloor > 0 ? wizard.costFloor : (wizard.suggestedPrice * 0.75).roundToDouble()),
          badge: isEnglish ? 'Minimum Safe Price' : (isMr ? 'किमान आधार किंमत' : 'न्यूनतम सुरक्षित मूल्य'),
          badgeColor: AppTheme.indigo,
          onTap: () => wizard.selectPrice(wizard.costFloor > 0 ? wizard.costFloor : (wizard.suggestedPrice * 0.75).roundToDouble()),
        ),
        const SizedBox(height: 10),

        // 2. Suggested Market Price Card (Recommended for e-commerce storefront)
        _buildPriceCard(
          title: l10n.translate('suggestedPrice'),
          subtitle: l10n.translate('suggestedPriceSub'),
          price: wizard.suggestedPrice > 0 ? wizard.suggestedPrice : 550.0,
          isSelected: wizard.acceptedPrice == (wizard.suggestedPrice > 0 ? wizard.suggestedPrice : 550.0),
          badge: isEnglish ? 'Recommended (Best for Web)' : (isMr ? 'शिफारस केलेले (सर्वोत्तम)' : 'सर्वोत्तम अनुशंसित'),
          badgeColor: AppTheme.terracotta,
          onTap: () => wizard.selectPrice(wizard.suggestedPrice > 0 ? wizard.suggestedPrice : 550.0),
        ),
        const SizedBox(height: 10),

        // 3. Premium Price Card (Boutique, heritage & exhibition tier)
        _buildPriceCard(
          title: l10n.translate('premiumPrice'),
          subtitle: isEnglish
              ? 'Boutique, heritage & gifting tier'
              : (isMr ? 'हेरिटेज व बुटीक प्रदर्शन किंमत' : 'हेरिटेज एवं प्रीमियम शिल्प मूल्य'),
          price: wizard.premiumPrice > 0 ? wizard.premiumPrice : (wizard.suggestedPrice * 1.30).roundToDouble(),
          isSelected: wizard.acceptedPrice == (wizard.premiumPrice > 0 ? wizard.premiumPrice : (wizard.suggestedPrice * 1.30).roundToDouble()),
          badge: isEnglish ? 'Exhibitions & Gifting' : (isMr ? 'प्रदर्शन व भेटवस्तू' : 'प्रदर्शनी एवं उपहार'),
          badgeColor: Colors.purple.shade700,
          onTap: () => wizard.selectPrice(wizard.premiumPrice > 0 ? wizard.premiumPrice : (wizard.suggestedPrice * 1.30).roundToDouble()),
        ),
        const SizedBox(height: 18),

        // ── 5. Artisan Custom Price Override & Warning ────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: wizard.priceOverrideWarning != null
                  ? Colors.red.shade400
                  : AppTheme.borderWarm,
              width: wizard.priceOverrideWarning != null ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEnglish
                    ? 'Set your own price'
                    : (isMr
                        ? "स्वतःची पसंतीची किंमत टाका"
                        : "अपनी मनपसंद कीमत तय करें"),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppTheme.textCharcoal),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customPriceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: isEnglish
                            ? 'For example: ${wizard.acceptedPrice.toStringAsFixed(0)}'
                            : "उदा. ${wizard.acceptedPrice.toStringAsFixed(0)}",
                        prefixText: "₹ ",
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.terracotta,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    onPressed: () async {
                      final val = double.tryParse(_customPriceCtrl.text.trim());
                      if (val == null || !val.isFinite || val <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Enter a valid positive price.')),
                        );
                        return;
                      }
                      await wizard.applyCustomPriceOverride(
                          val, auth.authToken ?? '');
                    },
                    child: Text(isEnglish
                        ? 'Apply'
                        : (isMr ? "लागू करा" : "लागू करें")),
                  ),
                ],
              ),
              if (wizard.priceOverrideWarning != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade400),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          wizard.priceOverrideWarning!,
                          style: TextStyle(
                              color: Colors.red.shade900,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // ── 6. Legitimate Comparable Products / Market Benchmark ──────────────
        if (wizard.comparableProducts.isNotEmpty) ...[
          Text(
            isEnglish
                ? 'Verified market comparisons:'
                : (isMr
                    ? "सत्यापित बाजार संदर्भ:"
                    : "तुलनात्मक बाज़ार संदर्भ:"),
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppTheme.textCharcoal),
          ),
          const SizedBox(height: 8),
          ...wizard.comparableProducts.map((comp) {
            final pTitle = comp['title'] as String? ?? 'Storefront product';
            final pPrice = (comp['price'] as num?)?.toDouble() ?? 0.0;
            final pSource = 'KarigarAI storefront';
            final pDate = comp['category'] as String? ?? '';
            final pScore =
                (comp['similarity_score'] as num?)?.toDouble() ?? 0.0;
            final pUrl = comp['product_url'] as String? ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          pTitle,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        "₹ ${pPrice.toStringAsFixed(0)}",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.indigo),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.indigo.shade200),
                        ),
                        child: Text(
                          pSource,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.indigo.shade800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        pDate,
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey.shade700),
                      ),
                      const Spacer(),
                      Text(
                        isEnglish
                            ? "${(pScore * 100).toStringAsFixed(0)}% match"
                            : "${(pScore * 100).toStringAsFixed(0)}% ${isMr ? 'जुळणी' : 'समानता'}",
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade800),
                      ),
                    ],
                  ),
                  if (pUrl.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      pUrl,
                      style: TextStyle(
                          fontSize: 10,
                          color: Colors.blue.shade700,
                          decoration: TextDecoration.underline),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
        ],

        // ── 7. Influencing Factors ───────────────────────────────────────────
        if (wizard.influencingFactors.isNotEmpty) ...[
          Text(
            isEnglish
                ? 'Factors affecting the price:'
                : (isMr
                    ? "किंमतीवर प्रभाव टाकणारे घटक:"
                    : "मूल्य निर्धारक घटक:"),
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppTheme.textCharcoal),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: wizard.influencingFactors.map((factor) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundSand,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Text(
                  factor,
                  style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textCharcoal,
                      fontWeight: FontWeight.w500),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
        ],

        // ── Research Sources & References Card ─────────────────────────────
        if (wizard.pricingSources.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.travel_explore_rounded, color: AppTheme.indigo, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      _localizedCopy(
                        auth,
                        english: 'Market Research Sources & References',
                        hindi: 'बाजार अनुसंधान स्रोत और संदर्भ',
                        marathi: 'बाजार संशोधन स्रोत आणि संदर्भ',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppTheme.indigo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...wizard.pricingSources.map((source) {
                  final sName = source['source']?.toString() ?? 'Market Source';
                  final sUrl = source['url']?.toString() ?? '';
                  final sTitle = source['comparable_title']?.toString() ?? '';
                  final sPrice = source['listed_price'] != null ? '₹ ${(source['listed_price'] as num).toStringAsFixed(0)}' : null;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                sTitle.isNotEmpty ? sTitle : sName,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (sPrice != null)
                              Text(sPrice, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.terracotta)),
                          ],
                        ),
                        if (sUrl.isNotEmpty)
                          Text(
                            sUrl,
                            style: TextStyle(fontSize: 11, color: Colors.blue.shade700, decoration: TextDecoration.underline),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const Divider(height: 8),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── Manual Pricing Option Button ─────────────────────────────────────
        Center(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.edit_note_rounded, color: AppTheme.indigo),
            label: Text(
              _localizedCopy(
                auth,
                english: 'Add Price Manually',
                hindi: 'मूल्य मैन्युअल रूप से जोड़ें',
                marathi: 'किंमत स्वतः प्रविष्ट करा',
              ),
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.indigo),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.indigo),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => _showManualPriceDialog(context, wizard, auth),
          ),
        ),
        const SizedBox(height: 14),

        // ── Prominent Approve or Argue / Disagree with Voice Buttons ─────────
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_rounded, size: 20),
                label: Text(
                  _localizedCopy(
                    auth,
                    english: 'Approve Price',
                    hindi: 'मूल्य स्वीकृत करें',
                    marathi: 'किंमत मंजूर करा',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.terracotta,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: wizard.isPricingLoading
                    ? null
                    : () async {
                        final priceToSave = wizard.customPriceOverride ?? wizard.suggestedPrice;
                        if (priceToSave > 0) {
                          await wizard.savePriceSelection(
                            token: auth.authToken ?? '',
                            price: priceToSave,
                            source: wizard.customPriceOverride != null ? 'custom' : 'suggested',
                          );
                        }
                        wizard.nextStep();
                      },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.record_voice_over_rounded, size: 20, color: Colors.deepOrange),
                label: Text(
                  _localizedCopy(
                    auth,
                    english: 'Argue Price (Voice)',
                    hindi: 'कीमत पर आपत्ति (बोलकर)',
                    marathi: 'किंमतीवर वाद / चर्चा (बोलून)',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.deepOrange),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.deepOrange, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: wizard.isPricingLoading
                    ? null
                    : () => _showPricePreferenceModal(context, wizard, auth),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showPricingChallengeDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    final contextController = TextEditingController();
    var reason = 'material_cost';
    const reasons = <String, String>{
      'material_cost': 'My material cost is higher',
      'labor': 'The craftsmanship requires more labor',
      'size_or_detail': 'My product is larger or more detailed',
      'market_difference': 'Similar products are priced differently',
      'other': 'Other reason',
    };
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Challenge price recommendation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reason,
                items: reasons.entries
                    .map((entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => reason = value);
                },
                decoration: const InputDecoration(
                    labelText: 'Why do you disagree?',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: contextController,
                maxLines: 3,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Additional details (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final detail = contextController.text.trim();
                Navigator.pop(dialogContext);
                await wizard.challengePricing(
                  token: auth.authToken ?? '',
                  reason: reason,
                  context: detail.isEmpty ? null : detail,
                );
              },
              child: const Text('Recheck current listings'),
            ),
          ],
        ),
      ),
    ).whenComplete(contextController.dispose);
  }

  Widget _buildCostRow(String title, String amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textCharcoal)),
          ),
          Text(amount,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textCharcoal)),
        ],
      ),
    );
  }

  void _showEditCostsDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    final matCtrl = TextEditingController(
        text: wizard.hasArtisanCostInputs
            ? wizard.materialCost.toStringAsFixed(2)
            : '');
    final hoursCtrl = TextEditingController(
        text: wizard.hasArtisanCostInputs ? wizard.laborHours.toString() : '');
    final rateCtrl = TextEditingController(
        text: wizard.hasArtisanCostInputs
            ? wizard.hourlyRate.toStringAsFixed(2)
            : '');
    final packCtrl = TextEditingController(
        text: wizard.hasArtisanCostInputs
            ? wizard.packagingCost.toStringAsFixed(2)
            : '');
    final shipCtrl = TextEditingController(
        text: wizard.hasArtisanCostInputs
            ? wizard.shippingCost.toStringAsFixed(2)
            : '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          _localizedCopy(auth,
              english: 'Edit cost details',
              hindi: 'लागत विवरण संपादित करें',
              marathi: 'खर्चाचा तपशील बदला'),
          style: const TextStyle(
              fontWeight: FontWeight.bold, color: AppTheme.terracotta),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: matCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _localizedCopy(auth,
                      english: 'Raw material cost (₹)',
                      hindi: 'सामग्री लागत (₹)',
                      marathi: 'कच्चा माल खर्च (₹)'),
                  border: const OutlineInputBorder(),
                  prefixText: "₹ ",
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: hoursCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: _localizedCopy(auth,
                      english: 'Work hours',
                      hindi: 'श्रम के घंटे',
                      marathi: 'कामाचे तास'),
                  border: const OutlineInputBorder(),
                  suffixText: _localizedCopy(
                    auth,
                    english: 'hrs',
                    hindi: 'घंटे',
                    marathi: 'तास',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: rateCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _localizedCopy(auth,
                      english: 'Hourly wage rate (₹)',
                      hindi: 'प्रति घंटा दर (₹)',
                      marathi: 'प्रति तास मजुरी (₹)'),
                  border: const OutlineInputBorder(),
                  prefixText: "₹ ",
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: packCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _localizedCopy(auth,
                      english: 'Packaging cost (₹)',
                      hindi: 'पैकेजिंग लागत (₹)',
                      marathi: 'पॅकेजिंग खर्च (₹)'),
                  border: const OutlineInputBorder(),
                  prefixText: "₹ ",
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: shipCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _localizedCopy(auth,
                      english: 'Shipping and delivery (₹)',
                      hindi: 'शिपिंग / परिवहन (₹)',
                      marathi: 'वाहतूक / डिलिव्हरी (₹)'),
                  border: const OutlineInputBorder(),
                  prefixText: "₹ ",
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_localizedCopy(auth,
                english: 'Cancel', hindi: 'रद्द करें', marathi: 'रद्द करा')),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.terracotta),
            onPressed: () async {
              final mCost = double.tryParse(matCtrl.text.trim()) ?? 0;
              final lHrs = double.tryParse(hoursCtrl.text.trim()) ?? 0;
              final hRate = double.tryParse(rateCtrl.text.trim()) ?? 0;
              final pCost = double.tryParse(packCtrl.text.trim()) ?? 0;
              final sCost = double.tryParse(shipCtrl.text.trim()) ?? 0;
              final values = [mCost, lHrs, hRate, pCost, sCost];
              if (values.any((value) => !value.isFinite || value < 0)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text('Costs must be valid non-negative amounts.')),
                );
                return;
              }
              final reason = mCost != wizard.materialCost
                  ? 'material_cost'
                  : (lHrs != wizard.laborHours || hRate != wizard.hourlyRate)
                      ? 'labor'
                      : 'other';
              wizard.setArtisanCosts(
                materialCost: mCost,
                laborHours: lHrs,
                hourlyRate: hRate,
                packagingCost: pCost,
                shippingCost: sCost,
              );
              Navigator.pop(ctx);
              await wizard.challengePricing(
                token: auth.authToken ?? '',
                reason: reason,
                context: 'Artisan updated cost information for this product.',
              );
            },
            child: Text(_localizedCopy(auth,
                english: 'Recalculate',
                hindi: 'पुनर्गणना करें',
                marathi: 'पुन्हा मोजा')),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard({
    required String title,
    required String subtitle,
    required double price,
    required bool isSelected,
    required String badge,
    required Color badgeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.terracotta : AppTheme.borderWarm,
            width: isSelected ? 2.5 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.terracotta.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppTheme.terracotta : AppTheme.textMuted,
              size: 26,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                              color: badgeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textMuted)),
                ],
              ),
            ),
            Text(
              "₹ ${price.toStringAsFixed(0)}",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppTheme.terracotta : AppTheme.textCharcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Step 5: Publish Live ──────────────────────────────────────────────────
  Widget _buildPublishStep(
      ProductWizardProvider wizard, AppLocalizations l10n, AuthProvider auth) {
    final isEnglish = auth.selectedLanguage == 'en';

    // ── 1. Success State ─────────────────────────────────────────────────────
    if (wizard.isPublished) {
      return Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 90,
            height: 90,
            decoration: const BoxDecoration(
              color: AppTheme.successGreen,
              shape: BoxShape.circle,
            ),
            child:
                const Icon(Icons.check_rounded, color: Colors.white, size: 54),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.translate('publishedSuccess'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.textCharcoal),
          ),
          if (wizard.publishedProductId != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.indigoLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _localizedCopy(auth,
                    english:
                        'Product ID: #${wizard.publishedProductId} (live on the website)',
                    hindi:
                        'उत्पाद क्रमांक: #${wizard.publishedProductId} (वेबसाइट पर उपलब्ध)',
                    marathi:
                        'उत्पादन क्रमांक: #${wizard.publishedProductId} (वेबसाइटवर थेट)'),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.indigo,
                    fontSize: 13),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            _localizedCopy(auth,
                english:
                    'Your product is now live on the KalaSathi marketplace. Buyers can view and purchase it.',
                hindi:
                    'आपका उत्पाद अब कलासाथी वेबसाइट पर उपलब्ध है। खरीदार इसे देख और खरीद सकते हैं।',
                marathi:
                    'तुमचे उत्पादन आता कलासाथी वेबसाइटवर उपलब्ध आहे. ग्राहक ते पाहू आणि खरेदी करू शकतात.'),
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: 14, color: AppTheme.textMuted, height: 1.4),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            icon: const Icon(Icons.storefront_rounded),
            label: Text(l10n.translate('viewWebsite')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.indigo,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            child: Text(_localizedCopy(auth,
                english: 'Back to dashboard',
                hindi: 'डैशबोर्ड पर वापस जाएँ',
                marathi: 'डॅशबोर्डवर परत जा')),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      );
    }

    // ── 2. Draft & Pre-Publish Review State ───────────────────────────────────
    final primaryImgBase64 = wizard.enhancedImageBase64;
    final matchingCategories = wizard.categories
        .where((item) => item['slug'] == wizard.categorySlug)
        .toList();
    final categoryName = matchingCategories.isEmpty
        ? wizard.categorySlug
        : matchingCategories.first['name']?.toString() ?? wizard.categorySlug;
    final displayTitle =
        isEnglish || wizard.titleHi.isEmpty ? wizard.titleEn : wizard.titleHi;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Draft indicator banner if already saved
        if (wizard.isDraftSaved || wizard.draftProductId != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.indigoLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.indigo.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.bookmark_added_rounded,
                    color: AppTheme.indigo, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _localizedCopy(auth,
                        english:
                            'Draft saved${wizard.draftProductId != null ? ' (#${wizard.draftProductId})' : ''}. Review and publish when ready.',
                        hindi:
                            'ड्राफ़्ट सुरक्षित है। प्रकाशित करने के लिए नीचे टैप करें।',
                        marathi:
                            'मसुदा सुरक्षित जतन केला आहे${wizard.draftProductId != null ? ' (#${wizard.draftProductId})' : ''}. आता प्रकाशित करा.'),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.indigo),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Product Summary Card with Actual Selected Image
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderWarm, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Actual Selected/Enhanced Image Thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 80,
                      height: 80,
                      color: Colors.grey.shade100,
                      child: primaryImgBase64 != null
                          ? (primaryImgBase64.startsWith('data:image')
                              ? Image.memory(
                                  base64Decode(
                                      primaryImgBase64.split(',').last),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.image,
                                      color: Colors.grey),
                                )
                              : Image.network(
                                  primaryImgBase64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.image,
                                      color: Colors.grey),
                                ))
                          : (wizard.photos.isNotEmpty
                              ? Image.memory(wizard.photos[0],
                                  fit: BoxFit.cover)
                              : const Icon(Icons.palette_rounded,
                                  size: 40, color: AppTheme.terracotta)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayTitle,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!isEnglish &&
                            wizard.titleEn.isNotEmpty &&
                            wizard.titleHi.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            wizard.titleEn,
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          _localizedCopy(auth,
                              english:
                                  'Price: ₹ ${wizard.acceptedPrice.toStringAsFixed(0)}',
                              hindi:
                                  'कीमत: ₹ ${wizard.acceptedPrice.toStringAsFixed(0)}',
                              marathi:
                                  'किंमत: ₹ ${wizard.acceptedPrice.toStringAsFixed(0)}'),
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.terracotta),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // 3 Selected Variation Thumbnails row
              if (wizard.selectedVariations.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _localizedCopy(auth,
                      english: 'Selected product photos:',
                      hindi: 'चयनित उत्पाद फ़ोटो:',
                      marathi: 'निवडलेले उत्पादन फोटो:'),
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textMuted),
                ),
                const SizedBox(height: 8),
                Row(
                  children:
                      wizard.selectedVariations.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final v = entry.value;
                    return Expanded(
                      child: Container(
                        height: 72,
                        margin: EdgeInsets.only(right: idx < 2 ? 8 : 0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: idx == 0
                                ? AppTheme.terracotta
                                : AppTheme.borderWarm,
                            width: idx == 0 ? 2 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _buildVariationThumbnail(v),
                              if (idx == 0)
                                Positioned(
                                  bottom: 2,
                                  left: 2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppTheme.terracotta,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      _localizedCopy(auth,
                                          english: 'MAIN',
                                          hindi: 'मुख्य',
                                          marathi: 'मुख्य'),
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _localizedCopy(auth,
                        english: 'Material:',
                        hindi: 'सामग्री:',
                        marathi: 'साहित्य:'),
                    style: const TextStyle(
                        fontSize: 13, color: AppTheme.textMuted),
                  ),
                  Text(
                    wizard.material.isNotEmpty
                        ? wizard.material
                        : _localizedCopy(auth,
                            english: 'Traditional handcrafted',
                            hindi: 'पारंपरिक हस्तनिर्मित',
                            marathi: 'पारंपरिक हस्तनिर्मित'),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _localizedCopy(auth,
                        english: 'Technique:',
                        hindi: 'तकनीक:',
                        marathi: 'कला पद्धत:'),
                    style: const TextStyle(
                        fontSize: 13, color: AppTheme.textMuted),
                  ),
                  Text(
                    wizard.technique.isNotEmpty
                        ? wizard.technique
                        : _localizedCopy(auth,
                            english: 'Handcrafted',
                            hindi: 'हस्तनिर्मित',
                            marathi: 'हस्तनिर्मित'),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (wizard.descriptionEn.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _localizedCopy(auth,
                          english: 'Description:',
                          hindi: 'विवरण:',
                          marathi: 'वर्णन:'),
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textMuted),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        wizard.descriptionEn.trim(),
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textCharcoal),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _localizedCopy(auth,
                        english: 'Available quantity:',
                        hindi: 'उपलब्ध स्टॉक:',
                        marathi: 'विक्रीसाठी उपलब्ध नग:'),
                    style: const TextStyle(
                        fontSize: 13, color: AppTheme.textMuted),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            size: 20, color: AppTheme.textMuted),
                        visualDensity: VisualDensity.compact,
                        onPressed: wizard.inventoryStock > 1
                            ? () => wizard
                                .setInventoryStock(wizard.inventoryStock - 1)
                            : null,
                      ),
                      Text(
                        _localizedCopy(auth,
                            english: '${wizard.inventoryStock} units',
                            hindi: '${wizard.inventoryStock} नग',
                            marathi: '${wizard.inventoryStock} नग'),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.indigo),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline,
                            size: 20, color: AppTheme.indigo),
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            wizard.setInventoryStock(wizard.inventoryStock + 1),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.successGreenLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.translate_rounded,
                        color: AppTheme.successGreen, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _localizedCopy(auth,
                            english: 'Listing ready in 12 Indian languages.',
                            hindi: '12 भारतीय भाषाओं में अनुवाद तैयार है।',
                            marathi: '१२ भारतीय भाषांमध्ये सूची तयार आहे.'),
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.successGreen,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Final review confirmations required before the publish action is enabled.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Final product review',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text('Product name: ${wizard.titleEn}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('Category: $categoryName'),
              if (wizard.material.trim().isNotEmpty)
                Text('Material: ${wizard.material}'),
              if (wizard.technique.trim().isNotEmpty)
                Text('Technique: ${wizard.technique}'),
              if (wizard.careInstructions.trim().isNotEmpty)
                Text('Care: ${wizard.careInstructions}'),
              if (wizard.seoKeywords.isNotEmpty)
                Text('Keywords: ${wizard.seoKeywords.join(', ')}'),
              if (wizard.voiceTranscript.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Original-language transcript',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                Text(wizard.voiceTranscript,
                    style: const TextStyle(color: AppTheme.textMuted)),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundSand,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(wizard.descriptionEn),
              ),
              TextButton.icon(
                onPressed:
                    wizard.isPublishing ? null : () => wizard.goToStep(1),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit product details'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: wizard.finalDescriptionConfirmed,
                onChanged: wizard.isPublishing
                    ? null
                    : (value) => wizard.confirmFinalDescription(value ?? false),
                title: const Text(
                    'I reviewed and approve this English description.'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const Divider(height: 18),
              TextField(
                controller: _finalPriceCtrl,
                focusNode: _finalPriceFocus,
                enabled: !wizard.isPublishing,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) {
                  final price = double.tryParse(value.trim());
                  wizard.acceptedPrice =
                      price != null && price.isFinite && price > 0 ? price : 0;
                },
                decoration: InputDecoration(
                  labelText: 'Final selling price (${wizard.currency})',
                  prefixText: '₹ ',
                  border: const OutlineInputBorder(),
                  helperText: wizard.hasSuggestedPrice
                      ? 'AI suggestion: ${wizard.currency} ${wizard.suggestedPrice.toStringAsFixed(0)} (advisory)'
                      : 'Set the price you want buyers to pay.',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: wizard.finalPriceConfirmed,
                onChanged: wizard.isPublishing
                    ? null
                    : (value) => wizard.confirmFinalPrice(value ?? false),
                title: const Text('I confirm this final selling price.'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // ── 3. Failure State Alert & Retry ────────────────────────────────────
        if (wizard.publishError != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.red.shade300),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: Colors.red, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _localizedCopy(auth,
                            english: 'Publishing failed',
                            hindi: 'प्रकाशन विफल',
                            marathi: 'प्रकाशन अयशस्वी'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                            fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        wizard.publishError!,
                        style:
                            TextStyle(color: Colors.red.shade900, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        // ── 4. Large Action Buttons (Save Draft + One-Tap Publish) ───────────
        ElevatedButton.icon(
          icon: wizard.isPublishing
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5),
                )
              : const Icon(Icons.rocket_launch_rounded, size: 26),
          label: Text(
            wizard.isPublishing
                ? _localizedCopy(auth,
                    english: 'Publishing…',
                    hindi: 'प्रकाशित हो रहा है...',
                    marathi: 'वेबसाइटवर प्रकाशित करत आहे...')
                : (wizard.publishError != null
                    ? _localizedCopy(auth,
                        english: 'Retry',
                        hindi: 'पुनः प्रयास करें',
                        marathi: 'पुन्हा प्रयत्न करा')
                    : l10n.translate('publishNow')),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.successGreen,
            padding: const EdgeInsets.symmetric(vertical: 18),
          ),
          onPressed: wizard.isPublishing || !wizard.canPublishProduct
              ? null
              : () => _confirmAndPublish(wizard, auth),
        ),
        const SizedBox(height: 12),

        if (!wizard.isPublishing) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.save_as_rounded,
                size: 20, color: AppTheme.indigo),
            label: Text(_localizedCopy(auth,
                english: 'Save draft',
                hindi: 'ड्राफ़्ट के रूप में सहेजें',
                marathi: 'मसुदा म्हणून जतन करा')),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.indigo),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () async {
              await wizard.saveAsDraft(auth.authToken ?? "mock_token");
            },
          ),
        ],
      ],
    );
  }

  Future<void> _confirmAndPublish(
      ProductWizardProvider wizard, AuthProvider auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Publish this product?'),
        content: Text(
          '${wizard.titleEn}\n${wizard.categorySlug}\n'
          '${wizard.currency} ${wizard.acceptedPrice.toStringAsFixed(0)}\n'
          'Three approved product images',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Review again'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm and publish'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await wizard.publishProduct(auth.authToken ?? '');
    }
  }

void _showManualPriceDialog(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    final priceCtrl = TextEditingController(
        text: wizard.customPriceOverride != null
            ? wizard.customPriceOverride!.toStringAsFixed(0)
            : (wizard.suggestedPrice > 0 ? wizard.suggestedPrice.toStringAsFixed(0) : ''));
    final matCtrl = TextEditingController(
        text: wizard.materialCost > 0 ? wizard.materialCost.toStringAsFixed(0) : '');
    final laborCtrl = TextEditingController(
        text: wizard.laborHours > 0 ? (wizard.laborHours * wizard.hourlyRate).toStringAsFixed(0) : '');
    final packCtrl = TextEditingController(
        text: wizard.packagingCost > 0 ? wizard.packagingCost.toStringAsFixed(0) : '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          _localizedCopy(auth,
              english: 'Add Price Manually',
              hindi: 'मूल्य मैन्युअल रूप से जोड़ें',
              marathi: 'किंमत स्वतः प्रविष्ट करा'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.terracotta),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Your Selling Price (₹) *',
                  border: OutlineInputBorder(),
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: matCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Material Cost (₹)',
                  border: OutlineInputBorder(),
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: laborCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Labor / Effort Cost (₹)',
                  border: OutlineInputBorder(),
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: packCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Packaging & Delivery (₹)',
                  border: OutlineInputBorder(),
                  prefixText: '₹ ',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_localizedCopy(auth, english: 'Cancel', hindi: 'रद्द करें', marathi: 'रद्द करा')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.terracotta),
            onPressed: () {
              final price = double.tryParse(priceCtrl.text.trim());
              if (price == null || price <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid price.')),
                );
                return;
              }
              wizard.setCustomPriceDirect(price);
              Navigator.pop(ctx);
            },
            child: Text(_localizedCopy(auth, english: 'Save Price', hindi: 'मूल्य सहेजें', marathi: 'किंमत जतन करा')),
          ),
        ],
      ),
    );
  }

  void _showPricePreferenceModal(
      BuildContext context, ProductWizardProvider wizard, AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              top: 24,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _localizedCopy(
                        auth,
                        english: 'Argue & Negotiate Price (Voice)',
                        hindi: 'मूल्य पर आपत्ति व चर्चा दर्ज करें',
                        marathi: 'किंमतीवर आक्षेप / चर्चा नोंदवा',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppTheme.terracotta),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _localizedCopy(
                    auth,
                    english: 'Speak naturally in Marathi, Hindi, or English. E.g., "The clay is hand-refined and took 8 hours, I need at least ₹750."',
                    hindi: 'अपनी भाषा में बोलें. उदा., "मिट्टी हाथ से तैयार की गई है और 8 घंटे लगे, मुझे कम से कम ₹750 चाहिए।"',
                    marathi: 'तुमच्या भाषेत सांगा. उदा., "माती हाताने शुद्ध केली आहे आणि ८ तास लागले, मला कमीत कमी ₹७५० हवे आहेत."',
                  ),
                  style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 20),

                // Microphone recording button
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      if (wizard.isRecording) {
                        await wizard.stopSpeechRecognition();
                      } else {
                        await wizard.startSpeechRecognition();
                      }
                      setSheetState(() {});
                    },
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: wizard.isRecording ? Colors.red : AppTheme.terracotta,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (wizard.isRecording ? Colors.red : AppTheme.terracotta).withOpacity(0.35),
                            blurRadius: 18,
                            spreadRadius: 4,
                          )
                        ],
                      ),
                      child: Icon(
                        wizard.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 44,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  wizard.isRecording
                      ? _localizedCopy(auth, english: 'Listening… speak now', hindi: 'सुन रहे हैं… बोलें', marathi: 'ऐकत आहोत… बोला')
                      : (wizard.voiceTranscript.isNotEmpty ? '"${wizard.voiceTranscript}"' : _localizedCopy(auth, english: 'Tap red mic to record your voice argument', hindi: 'आपत्ति रिकॉर्ड करने के लिए माइक दबाएं', marathi: 'तुमचा आक्षेप सांगण्यासाठी माइक दाबा')),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: wizard.isRecording ? Colors.red : AppTheme.textCharcoal,
                  ),
                ),
                const SizedBox(height: 20),

                ElevatedButton.icon(
                  icon: const Icon(Icons.travel_explore_rounded),
                  label: Text(
                    _localizedCopy(
                      auth,
                      english: 'Search Web Again & Re-evaluate Price',
                      hindi: 'बाज़ार में पुनः खोज कर नया मूल्य निकालें',
                      marathi: 'इंटरनेटवर पुन्हा शोधून योग्य किंमत ठरवा',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    final feedback = wizard.voiceTranscript.trim().isNotEmpty
                        ? wizard.voiceTranscript.trim()
                        : _localizedCopy(
                            auth,
                            english: 'I need a higher price based on market rates',
                            hindi: 'मुझे बाजार भाव के अनुसार अधिक कीमत चाहिए',
                            marathi: 'मला बाजारपेठेपेक्षा जास्त किंमत हवी आहे',
                          );
                    Navigator.pop(ctx);
                    await wizard.submitVoicePricingFeedback(
                      voiceFeedback: feedback,
                      token: auth.authToken ?? '',
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CheckeredPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()..color = const Color(0xFFF3F4F6);
    final paint2 = Paint()..color = const Color(0xFFE5E7EB);
    const squareSize = 16.0;

    for (double y = 0; y < size.height; y += squareSize) {
      for (double x = 0; x < size.width; x += squareSize) {
        final isEven = ((x / squareSize).floor() + (y / squareSize).floor()) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(x, y, squareSize, squareSize),
          isEven ? paint1 : paint2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
