import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../localization/locale_provider.dart';
import '../router/app_routes.dart';

class FoundationScreen extends ConsumerWidget {
  const FoundationScreen({super.key, this.isPreview = false});

  final bool isPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = ref.watch(localeProvider).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            key: const Key('language_button'),
            onPressed: () {
              ref.read(localeProvider.notifier).toggleLanguage();
            },
            child: Text(isArabic ? 'English' : 'العربية'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isPreview ? Icons.check_circle_outline : Icons.pets_rounded,
                  size: 84,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  isPreview
                      ? (isArabic ? 'التنقل يعمل' : 'Navigation works')
                      : 'PetCare',
                  style: Theme.of(context).textTheme.headlineLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  isArabic
                      ? 'الأساس البرمجي لتطبيق PetCare'
                      : 'Frontend Foundation',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('navigation_button'),
                    onPressed: () {
                      context.go(
                        isPreview ? AppRoutes.home : AppRoutes.preview,
                      );
                    },
                    child: Text(
                      isPreview
                          ? (isArabic ? 'العودة' : 'Go back')
                          : (isArabic ? 'اختبار التنقل' : 'Test navigation'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
