import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/workspace_summary.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showProjectSelectionModal({
  required BuildContext context,
  required List<WorkspaceSummary> workspaces,
  required void Function(String workspaceId) onSelected,
}) {
  final isMobile = MediaQuery.sizeOf(context).width < 600;
  if (isMobile) {
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _ProjectPickerContent(
        workspaces: workspaces,
        onSelected: (id) {
          onSelected(id);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: _ProjectPickerContent(
          workspaces: workspaces,
          onSelected: (id) {
            onSelected(id);
            Navigator.of(context).pop();
          },
        ),
      ),
    ),
  );
}

class _ProjectPickerContent extends StatelessWidget {
  const _ProjectPickerContent({
    required this.workspaces,
    required this.onSelected,
  });

  final List<WorkspaceSummary> workspaces;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('More than one project detected', style: AppTextStyles.title),
          const SizedBox(height: 8),
          const Text('Please select one to continue.', style: AppTextStyles.body),
          const SizedBox(height: 16),
          if (workspaces.isEmpty)
            const StateView(
              icon: Icons.error_outline,
              title: 'Unable to load projects',
              message: 'Please try again.',
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: workspaces.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final workspace = workspaces[index];
                  return _WorkspaceTile(
                    workspace: workspace,
                    onTap: () => onSelected(workspace.id),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkspaceTile extends StatelessWidget {
  const _WorkspaceTile({required this.workspace, required this.onTap});

  final WorkspaceSummary workspace;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            MemberAvatar(
              name: workspace.name,
              imageUrl:
                  workspace.avatarUrl.isEmpty ? null : workspace.avatarUrl,
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workspace.name,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.onSurface),
                  ),
                  Text(
                    '${workspace.organizationName} · ${workspace.teamCount} teams',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.outline),
          ],
        ),
      ),
    );
  }
}