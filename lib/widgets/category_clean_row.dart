/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'package:arclauncher/providers/apps_service.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/app_card.dart';
import 'package:arclauncher/widgets/category_container_common.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app.dart';
import '../models/category.dart';

class CategoryCleanRow extends StatelessWidget
{
  final Category category;
  final List<App> applications;

  final bool isFirstSection;
  final double scrollAlignment;
  final VoidCallback? onAppFocused;

  CategoryCleanRow({
    Key? key,
    required this.category,
    required this.applications,
    this.isFirstSection = false,
    this.scrollAlignment = 0.5,
    this.onAppFocused,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final showAppNames = context.select<SettingsService, bool>((s) => s.showAppNamesBelowIcons);
    Widget categoryContent;
    if (applications.isEmpty) {
      categoryContent = categoryContainerEmptyState(context);
    }
    else {
      categoryContent = LayoutBuilder(
        builder: (context, constraints) {
          final rowHeight = appCardRowExtentFromContentWidth(constraints.maxWidth)
              + (showAppNames ? kAppNameLabelHeight : 0);
          return SizedBox(
            height: rowHeight,
            child: Row(
              // Slots follow the category's own column count setting; the static
              // default of 6 ignored it, so apps beyond six in the Favorites dock
              // were invisible and seven tiles never fit.
              children: List.generate(category.columnsCount, (index) {
                if (index < applications.length) {
                  return Expanded(
                    child: Padding(
                      key: ValueKey(applications[index].packageName),
                      padding: const EdgeInsets.symmetric(
                        horizontal: kAppCardHorizontalPadding,
                        vertical: kAppCardVerticalPadding,
                      ),
                      child: AppCard(
                        category: category,
                        application: applications[index],
                        autofocus: index == 0,
                        handleUpNavigationToSettings: isFirstSection,
                        scrollAlignment: scrollAlignment,
                        enforceAspectRatio: false,
                        onFocused: onAppFocused,
                        onMove: (direction) => _onMove(context, direction, index),
                        onMoveEnd: () => _onMoveEnd(context),
                      ),
                    ),
                  );
                } else {
                  return const Expanded(child: SizedBox.shrink());
                }
              }),
            ),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        categoryContent
      ],
    );
  }

  // TO DO : refractor duplicate _onMove code
  void _onMove(BuildContext context, AxisDirection direction, int index) {
    int newIndex = 0;

    if (direction == AxisDirection.right && index < applications.length - 1) {
      newIndex = index + 1;
    } else if (direction == AxisDirection.left && index > 0) {
      newIndex = index - 1;
    } else {
      // Ignore UP/DOWN or at boundaries
      return;
    }

    final appsService = context.read<AppsService>();
    final movingApp = applications[index];
    final realOldIndex = category.applications.indexOf(movingApp);
    final realNewIndex = category.applications.indexOf(applications[newIndex]);
    if (realOldIndex >= 0 && realNewIndex >= 0) {
      appsService.reorderApplication(category, realOldIndex, realNewIndex);
      // Set pending focus so the app at the new position will request focus
      appsService.setPendingReorderFocus(movingApp.packageName, category.id);
    }
  }

  void _onMoveEnd(BuildContext context) {
    final appsService = context.read<AppsService>();
    appsService.saveApplicationOrderInCategory(category);
  }
}
