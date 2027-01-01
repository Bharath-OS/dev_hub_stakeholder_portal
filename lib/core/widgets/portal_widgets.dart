import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_radii.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_spacing.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/feature_task.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          textStyle: AppTextStyles.button,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.onPrimary,
                ),
              )
            : Text(label),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.strongBorder),
          backgroundColor: AppColors.surfaceContainerLowest,
          foregroundColor: AppColors.onSurface,
          textStyle: AppTextStyles.button.copyWith(color: AppColors.onSurface),
        ),
        child: Text(label),
      ),
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.warningContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, color: AppColors.onWarningContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.onWarningContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.iconBackground = AppColors.errorContainer,
    this.iconColor = AppColors.onErrorContainer,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color iconBackground;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppLayout.inviteCardMaxWidth,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppTextStyles.heading,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 24),
                PrimaryButton(label: actionLabel!, onPressed: onAction),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.height = 16,
    this.width,
    this.radius = AppRadii.sm,
  });

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.skeletonBase,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.strongBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
          ),
          if (trailing != null) ...[const SizedBox(height: 12), trailing!],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final TaskWorkflowStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(status);
    return _ShrinkableChip(
      background: colors.$1,
      foreground: colors.$2,
      label: taskWorkflowStatusLabel(status),
      radius: AppRadii.pill,
      horizontalPadding: 10,
    );
  }

  (Color, Color) _colors(TaskWorkflowStatus status) {
    switch (status) {
      case TaskWorkflowStatus.todo:
        return (AppColors.secondaryContainer, AppColors.onSecondaryContainer);
      case TaskWorkflowStatus.inProgress:
        return (AppColors.infoContainer, AppColors.onInfoContainer);
      case TaskWorkflowStatus.inReview:
        return (AppColors.warningContainer, AppColors.onWarningContainer);
      case TaskWorkflowStatus.done:
        return (AppColors.successContainer, AppColors.onSuccessContainer);
    }
  }
}

class PriorityChip extends StatelessWidget {
  const PriorityChip({super.key, required this.priority});

  final String? priority;

  @override
  Widget build(BuildContext context) {
    final raw = (priority ?? AppCopy.defaultPriority).trim();
    final value = raw.isEmpty ? AppCopy.defaultPriority : raw.toLowerCase();
    final colors = switch (value) {
      'critical' => (AppColors.errorContainer, AppColors.onErrorContainer),
      'high' => (AppColors.tertiaryFixed, AppColors.onTertiaryFixed),
      'low' => (AppColors.secondaryContainer, AppColors.onSecondaryContainer),
      _ => (AppColors.primaryFixed, AppColors.onPrimaryFixed),
    };
    return _ShrinkableChip(
      background: colors.$1,
      foreground: colors.$2,
      label: value[0].toUpperCase() + value.substring(1),
      radius: AppRadii.pill,
      horizontalPadding: 10,
    );
  }
}

class PrBadge extends StatelessWidget {
  const PrBadge({super.key, required this.linkedPr});

  final LinkedPr linkedPr;

  @override
  Widget build(BuildContext context) {
    final label = linkedPr.merged
        ? 'Merged'
        : linkedPr.state == 'open'
        ? 'Open'
        : 'Closed';
    final colors = linkedPr.merged
        ? (AppColors.successContainer, AppColors.onSuccessContainer)
        : linkedPr.state == 'open'
        ? (AppColors.infoContainer, AppColors.onInfoContainer)
        : (AppColors.secondaryContainer, AppColors.onSecondaryContainer);

    return InkWell(
      onTap: linkedPr.htmlUrl.isEmpty
          ? null
          : () => launchUrl(
              Uri.parse(linkedPr.htmlUrl),
              mode: LaunchMode.externalApplication,
            ),
      child: _ShrinkableChip(
        background: colors.$1,
        foreground: colors.$2,
        label: 'PR #${linkedPr.number} · $label',
        radius: AppRadii.sm,
        horizontalPadding: 8,
      ),
    );
  }
}

class _ShrinkableChip extends StatelessWidget {
  const _ShrinkableChip({
    required this.background,
    required this.foreground,
    required this.label,
    required this.radius,
    required this.horizontalPadding,
  });

  final Color background;
  final Color foreground;
  final String label;
  final double radius;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final chip = Container(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(color: foreground),
          ),
        );
        if (!constraints.maxWidth.isFinite) return chip;
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth),
          child: chip,
        );
      },
    );
  }
}

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 40,
  });

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size),
        child: CachedNetworkImage(
          imageUrl: imageUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => _fallback(initials),
        ),
      );
    }
    return _fallback(initials);
  }

  Widget _fallback(String initials) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primaryFixed,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: AppTextStyles.caption.copyWith(color: AppColors.onPrimaryFixed),
      ),
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({super.key, required this.child});

  final Widget child;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < AppLayout.mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= AppLayout.mobileBreakpoint &&
        width < AppLayout.desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= AppLayout.desktopBreakpoint;

  static double pagePadding(BuildContext context) {
    if (isDesktop(context)) return AppSpacing.desktopPagePadding;
    if (isTablet(context)) return AppSpacing.tabletPagePadding;
    return AppSpacing.mobilePagePadding;
  }

  @override
  Widget build(BuildContext context) => child;
}
