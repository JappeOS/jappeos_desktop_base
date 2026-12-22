//  jappeos_desktop_base, Base widgets and tools used by the greeter and the desktop environment.
//  Copyright (C) 2026  The JappeOS team.
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU Affero General Public License as
//  published by the Free Software Foundation, either version 3 of the
//  License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU Affero General Public License for more details.
//
//  You should have received a copy of the GNU Affero General Public License
//  along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'dart:async';

import 'package:jappeos_services/jappeos_services.dart';
import 'package:jdwm/jdwm.dart';
import 'package:provider/provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' hide ColorScheme;
import 'package:nested/nested.dart';

import '../keybinds/global_keybind_scope.dart';
import '../keybinds/global_keybind_service.dart';

class ShellApp extends StatefulWidget {
  final List<SingleChildWidget> providers;
  final String title;
  final bool debugShowMaterialGrid;
  final bool showPerformanceOverlay;
  final bool showSemanticsDebugger;
  final bool debugShowCheckedModeBanner;
  final ThemeData theme;
  final ThemeData? darkTheme;
  final bool enableThemeAnimation;
  final Map<ShortcutActivator, Intent>? shortcuts;
  final Map<Type, Action<Intent>>? actions;
  final GlobalKeybindService? keybinds;
  final GlobalKey<WindowManagerState> wmKey;
  final bool disableWindowManager;
  final List<MonitorConfig> monitors;
  final List<MonitorConfig> Function(BuildContext, List<MonitorConfig>)? monitorLayoutBuilder;
  final Widget Function(BuildContext, MonitorConfig)? monitorBuilder;
  final Widget Function(BuildContext, MonitorConfig)? monitorOverlayBuilder;
  final Widget Function(BuildContext, Widget)? wrapBuilder;

  const ShellApp({
    super.key,
    this.providers = const [],
    this.title = '',
    this.debugShowMaterialGrid = false,
    this.showPerformanceOverlay = false,
    this.showSemanticsDebugger = false,
    this.debugShowCheckedModeBanner = true,
    this.theme = const ThemeData(),
    this.darkTheme,
    this.enableThemeAnimation = true,
    this.shortcuts,
    this.actions,
    this.keybinds,
    required this.wmKey,
    this.disableWindowManager = false,
    this.monitors = const [],
    this.monitorLayoutBuilder,
    this.monitorBuilder,
    this.monitorOverlayBuilder,
    this.wrapBuilder,
  });

  @override
  State<ShellApp> createState() => _ShellAppState();
}

class _ShellAppState extends State<ShellApp> {
  static const int _kInitThemeTimeoutMs = 50;
  late final Timer _initTimer;
  bool _initTimerRanOut = false;

  @override
  void initState() {
    super.initState();
    _initTimer = Timer(
      const Duration(milliseconds: _kInitThemeTimeoutMs),
      () => setState(() => _initTimerRanOut = true),
    );
  }

  @override
  void dispose() {
    _initTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    return JappeosServiceProvider(
      child: MultiProvider(
        providers: [
          ...widget.providers,
        ],
        builder: (context, _) {
          final scheme = context.select<DesktopSettingsService, ColorScheme?>(
            (v) => v.appearanceColorScheme,
          );

          ThemeMode mode;
          if (scheme == ColorScheme.light) {
            mode = ThemeMode.light;
            _initTimer.cancel();
          } else if (scheme == ColorScheme.dark) {
            mode = ThemeMode.dark;
            _initTimer.cancel();
          } else {
            mode = ThemeMode.system;
          }

          return !_initTimer.isActive || _initTimerRanOut ? _globalKeybindScope(
            keybinds: widget.keybinds,
            child: _wrap(
              context: context,
              child: MediaQuery(
                // TODO: Correctly integrate system text scaling by changing scales of icons and other UI elements with text.
                data: mediaQuery.copyWith(textScaler: const TextScaler.linear(1.0)),
                child: ShadcnApp(
                  title: widget.title,
                  debugShowMaterialGrid: widget.debugShowMaterialGrid,
                  showPerformanceOverlay: widget.showPerformanceOverlay,
                  showSemanticsDebugger: widget.showSemanticsDebugger,
                  debugShowCheckedModeBanner: widget.debugShowCheckedModeBanner,
                  theme: widget.theme,
                  darkTheme: widget.darkTheme,
                  themeMode: mode,
                  enableThemeAnimation: widget.enableThemeAnimation,
                  shortcuts: widget.shortcuts,
                  actions: widget.actions,
                  home: Scaffold(
                    backgroundColor: Colors.black,
                    child: SortableLayer(
                      clipBehavior: Clip.none,
                      child: WindowManager(
                        key: widget.wmKey,
                        monitors: widget.monitors,
                        monitorLayoutBuilder: widget.monitorLayoutBuilder,
                        monitorBuilder: widget.monitorBuilder,
                        monitorOverlayBuilder: widget.monitorOverlayBuilder,
                        windowsVisible: !widget.disableWindowManager,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ) : SizedBox.shrink();
        },
      ),
    );
  }

  Widget _wrap({
    required BuildContext context,
    required Widget child
  }) {
    if (widget.wrapBuilder == null) {
      return child;
    }
    return widget.wrapBuilder!.call(
      context,
      child,
    );
  }

  Widget _globalKeybindScope({
    GlobalKeybindService? keybinds,
    required Widget child,
  }) {
    if (keybinds == null) {
      return child;
    }
    return GlobalKeybindScope(
      keybinds: keybinds,
      child: child,
    );
  }
}