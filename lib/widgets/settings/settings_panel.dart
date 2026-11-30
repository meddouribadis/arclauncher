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

import 'package:arclauncher/widgets/side_panel_dialog.dart';
import 'package:arclauncher/widgets/settings/applications_panel_page.dart';
import 'package:arclauncher/widgets/settings/launcher_sections_panel_page.dart';
import 'package:arclauncher/widgets/settings/gradient_panel_page.dart';
import 'package:arclauncher/widgets/settings/reddit_subreddits_panel_page.dart';
import 'package:arclauncher/widgets/settings/reddit_wallpaper_panel_page.dart';
import 'package:arclauncher/widgets/settings/unsplash_slideshow_panel_page.dart';
import 'package:arclauncher/widgets/settings/openverse_slideshow_panel_page.dart';
import 'package:arclauncher/widgets/settings/launcher_section_panel_page.dart';
import 'package:arclauncher/widgets/settings/settings_panel_page.dart';
import 'package:arclauncher/widgets/settings/status_bar_panel_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_panel_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_hour_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_providers_page.dart';
import 'package:arclauncher/widgets/settings/wifi_usage_period_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_sources_page.dart';
import 'package:arclauncher/widgets/settings/hero_backdrop_quality_page.dart';
import 'package:arclauncher/widgets/settings/back_button_action_page.dart';
import 'package:arclauncher/widgets/settings/date_time_format_page.dart';
import 'package:arclauncher/widgets/settings/app_details_page.dart';
import 'package:arclauncher/widgets/settings/accent_color_page.dart';
import 'package:arclauncher/widgets/settings/brightness_settings_page.dart';
import 'package:arclauncher/widgets/settings/appearance_panel_page.dart';
import 'package:arclauncher/widgets/settings/focus_border_thickness_page.dart';
import 'package:arclauncher/widgets/settings/misc_panel_page.dart';
import 'package:arclauncher/widgets/settings/watch_next_panel_page.dart';
import 'package:arclauncher/widgets/settings/watch_next_max_items_page.dart';
import 'package:arclauncher/widgets/settings/interface_settings_page.dart';
import 'package:arclauncher/widgets/settings/general_settings_page.dart';
import 'package:arclauncher/widgets/settings/screensaver_clock_style_page.dart';
import 'package:arclauncher/models/app.dart';
import 'package:arclauncher/widgets/settings/slideshow_sources_panel_page.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:arclauncher/widgets/baked_paint.dart';
import 'package:flutter/material.dart';

class SettingsPanel extends StatefulWidget {
  final String? initialRoute;

  const SettingsPanel({Key? key, this.initialRoute}) : super(key: key);

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !await _navigatorKey.currentState!.maybePop(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            // Tap outside to close. A single gradient scrim adds depth next to
            // the panel without a second full-screen colour layer; the dialog is
            // opened with a transparent barrier, so these colours include it.
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: const SizedBox.expand(child: BakedPaint(resolution: 0.125, painter: _ScrimPainter())),
            ),
            // The side panel
            SidePanelDialog(
              width: SettingsStyle.panelWidth,
              isRightSide: false,
              child: Navigator(
                key: _navigatorKey,
                initialRoute: widget.initialRoute ?? SettingsPanelPage.routeName,
                onGenerateRoute: (settings) {
                  switch (settings.name) {
                    case SettingsPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => SettingsPanelPage());
                    case GeneralSettingsPage.routeName:
                      return _FastPageRoute(builder: (_) => GeneralSettingsPage());
                    case InterfaceSettingsPage.routeName:
                      return _FastPageRoute(builder: (_) => InterfaceSettingsPage());
                    case WallpaperPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => WallpaperPanelPage());
                    case WallpaperHourPage.routeName:
                      return _FastPageRoute(
                        builder: (_) => WallpaperHourPage(section: settings.arguments as WallpaperDayNight),
                      );
                    case WallpaperProvidersPage.routeName:
                      return _FastPageRoute(builder: (_) => WallpaperProvidersPage());
                    case StatusBarPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => StatusBarPanelPage());
                    case GradientPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => GradientPanelPage());
                    case SlideshowSourcesPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => SlideshowSourcesPanelPage());
                    case UnsplashSlideshowPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => UnsplashSlideshowPanelPage());
                    case OpenverseSlideshowPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => const OpenverseSlideshowPanelPage());
                    case RedditWallpaperPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => const RedditWallpaperPanelPage());
                    case RedditSubredditsPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => const RedditSubredditsPanelPage());
                    case WallpaperSourcesPage.routeName:
                      return _FastPageRoute(builder: (_) => WallpaperSourcesPage());
                    case HeroBackdropQualityPage.routeName:
                      return _FastPageRoute(builder: (_) => HeroBackdropQualityPage());
                    case ApplicationsPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => ApplicationsPanelPage());
                    case LauncherSectionsPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => LauncherSectionsPanelPage());
                    case LauncherSectionPanelPage.routeName:
                      return _FastPageRoute(
                        builder: (_) => LauncherSectionPanelPage(sectionIndex: settings.arguments as int?),
                      );
                    case WifiUsagePeriodPage.routeName:
                      return _FastPageRoute(builder: (_) => WifiUsagePeriodPage());
                    case BackButtonActionPage.routeName:
                      return _FastPageRoute(builder: (_) => BackButtonActionPage());
                    case DateTimeFormatPage.routeName:
                      return _FastPageRoute(builder: (_) => DateTimeFormatPage());
                    case AppearancePanelPage.routeName:
                      return _FastPageRoute(builder: (_) => const AppearancePanelPage());
                    case FocusBorderThicknessPage.routeName:
                      return _FastPageRoute(builder: (_) => const FocusBorderThicknessPage());
                    case MiscPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => MiscPanelPage());
                    case WatchNextPanelPage.routeName:
                      return _FastPageRoute(builder: (_) => const WatchNextPanelPage());
                    case WatchNextMaxItemsPage.routeName:
                      return _FastPageRoute(builder: (_) => const WatchNextMaxItemsPage());
                    case ScreensaverClockStylePage.routeName:
                      return _FastPageRoute(builder: (_) => const ScreensaverClockStylePage());
                    case AccentColorPage.routeName:
                      return _FastPageRoute(builder: (_) => AccentColorPage());
                    case BrightnessSettingsPage.routeName:
                      return _FastPageRoute(builder: (_) => BrightnessSettingsPage());
                    case AppDetailsPage.routeName:
                      return _FastPageRoute(builder: (_) => AppDetailsPage(application: settings.arguments as App));
                    default:
                      throw ArgumentError.value(settings.name, "settings.name", "Route not supported.");
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A faster page route: a staggered fade + slide instead of the default Material
/// transition. Both effects are composited, so navigation stays smooth on
/// low-power TV boxes.
///
/// To prevent the outgoing and incoming menus from mixing (ghosting / double
/// exposure over the shared glass panel background), the transition uses a
/// sequential fade-through:
/// - The outgoing menu fades out quickly while shifting slightly left.
/// - The incoming menu fades in smoothly while sliding in from the right.
/// On reverse (back button), the current submenu fades out quickly to the right
/// while the parent menu fades back in from the left.
class FastPageRoute<T> extends PageRouteBuilder<T> {
  FastPageRoute({required WidgetBuilder builder, RouteSettings? settings})
      : super(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 140),
          reverseTransitionDuration: const Duration(milliseconds: 110),
          pageBuilder: (context, animation, secondaryAnimation) => builder(context),
          transitionsBuilder: buildPageTransitions,
        );

  static Widget buildPageTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // When this route is pushed (animation: 0 -> 1):
    // It fades in during [0.45, 1.0] and slides in from the right.
    // When popped (animation: 1 -> 0):
    // It fades out during [1.0 -> 0.45] and slides back to the right.
    final primaryFade = animation.drive(
      CurveTween(
        curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    final primarySlide = animation.drive(
      Tween<Offset>(
        begin: const Offset(0.04, 0),
        end: Offset.zero,
      ).chain(
        CurveTween(
          curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
        ),
      ),
    );

    // When another route is pushed on top of this one (secondaryAnimation: 0 -> 1):
    // This route fades out during [0.0, 0.40] and shifts slightly left.
    // When that top route is popped (secondaryAnimation: 1 -> 0):
    // This route fades back in during [0.40 -> 0.0] and shifts back from the left.
    final secondaryFade = secondaryAnimation.drive(
      Tween<double>(begin: 1.0, end: 0.0).chain(
        CurveTween(
          curve: const Interval(0.0, 0.40, curve: Curves.easeInCubic),
        ),
      ),
    );
    final secondarySlide = secondaryAnimation.drive(
      Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.02, 0),
      ).chain(
        CurveTween(
          curve: const Interval(0.0, 0.50, curve: Curves.easeInCubic),
        ),
      ),
    );

    return SlideTransition(
      position: secondarySlide,
      child: FadeTransition(
        opacity: secondaryFade,
        child: SlideTransition(
          position: primarySlide,
          child: FadeTransition(
            opacity: primaryFade,
            child: child,
          ),
        ),
      ),
    );
  }
}

typedef _FastPageRoute<T> = FastPageRoute<T>;

class _ScrimPainter extends CustomPainter {
  const _ScrimPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xCA000000), Color(0x96000000)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_ScrimPainter oldDelegate) => false;
}
