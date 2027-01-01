import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_contrast.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_radii.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_spacing.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('spacing scale', () {
    test('uses 4/8/12/16/24/32/48', () {
      expect(AppSpacing.xxs, 4);
      expect(AppSpacing.xs, 8);
      expect(AppSpacing.sm, 12);
      expect(AppSpacing.md, 16);
      expect(AppSpacing.lg, 24);
      expect(AppSpacing.xl, 32);
      expect(AppSpacing.xxl, 48);
    });

    test('page paddings are 16/24/32', () {
      expect(AppSpacing.mobilePagePadding, 16);
      expect(AppSpacing.tabletPagePadding, 24);
      expect(AppSpacing.desktopPagePadding, 32);
    });
  });

  group('radii', () {
    test('uses 8/12/16/999', () {
      expect(AppRadii.sm, 8);
      expect(AppRadii.md, 12);
      expect(AppRadii.lg, 16);
      expect(AppRadii.pill, 999);
    });
  });

  group('AppContrast.ratio', () {
    test('matches known WCAG pairs', () {
      expect(
        AppContrast.ratio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.01),
      );
      expect(
        AppContrast.ratio(const Color(0xFFFFFFFF), const Color(0xFF000000)),
        closeTo(21, 0.01),
      );
      expect(
        AppContrast.ratio(const Color(0xFF777777), const Color(0xFF777777)),
        closeTo(1, 0.001),
      );
      expect(
        AppContrast.ratio(const Color(0xFF767676), const Color(0xFFFFFFFF)),
        closeTo(4.54, 0.05),
      );
    });

    test('is commutative', () {
      final forward = AppContrast.ratio(AppColors.captionText, AppColors.white);
      final reverse = AppContrast.ratio(AppColors.white, AppColors.captionText);
      expect(forward, closeTo(reverse, 0.0001));
    });
  });

  group('token contrast', () {
    test(
      'captionText is at least 4.5:1 on background, white, and surfaceContainer',
      () {
        expect(
          AppContrast.ratio(AppColors.captionText, AppColors.background),
          greaterThanOrEqualTo(AppContrast.bodyTextMinimum),
        );
        expect(
          AppContrast.ratio(AppColors.captionText, AppColors.white),
          greaterThanOrEqualTo(AppContrast.bodyTextMinimum),
        );
        expect(
          AppContrast.ratio(AppColors.captionText, AppColors.surfaceContainer),
          greaterThanOrEqualTo(AppContrast.bodyTextMinimum),
        );
      },
    );

    test('strongBorder is at least 3.0:1 on white and background', () {
      expect(
        AppContrast.ratio(AppColors.strongBorder, AppColors.white),
        greaterThanOrEqualTo(AppContrast.uiComponentMinimum),
      );
      expect(
        AppContrast.ratio(AppColors.strongBorder, AppColors.background),
        greaterThanOrEqualTo(AppContrast.uiComponentMinimum),
      );
    });

    test('progressTrack is at least 3.0:1 on white', () {
      expect(
        AppContrast.ratio(AppColors.progressTrack, AppColors.white),
        greaterThanOrEqualTo(AppContrast.uiComponentMinimum),
      );
    });

    test('skeletonBase is at least 1.5:1 on background and white', () {
      expect(
        AppContrast.ratio(AppColors.skeletonBase, AppColors.background),
        greaterThanOrEqualTo(1.5),
      );
      expect(
        AppContrast.ratio(AppColors.skeletonBase, AppColors.white),
        greaterThanOrEqualTo(1.5),
      );
    });

    test('AppTextStyles.caption meets 4.5:1 on background and white', () {
      final captionColor = AppTextStyles.caption.color;
      expect(captionColor, isNotNull);
      expect(
        AppContrast.ratio(captionColor!, AppColors.background),
        greaterThanOrEqualTo(AppContrast.bodyTextMinimum),
        reason:
            'Caption currently uses outline #777587, which is below 4.5:1 on the page background.',
      );
      expect(
        AppContrast.ratio(captionColor, AppColors.white),
        greaterThanOrEqualTo(AppContrast.bodyTextMinimum),
        reason:
            'Caption currently uses outline #777587, which is below 4.5:1 on white.',
      );
    });

    test('onPrimary on primary meets 4.5:1', () {
      expect(
        AppContrast.ratio(AppColors.onPrimary, AppColors.primary),
        greaterThanOrEqualTo(AppContrast.bodyTextMinimum),
      );
    });
  });
}
