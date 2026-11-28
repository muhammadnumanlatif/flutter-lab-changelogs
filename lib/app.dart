import 'package:flutter/material.dart';

import 'core/config/api_config.dart';
import 'core/theme/motion_tokens.dart';
import 'core/widgets/rive_state_widgets.dart';
import 'features/diagnostics/presentation/api_health_screen.dart';
import 'features/projects/presentation/app_controller.dart';
import 'features/projects/presentation/explore_screen.dart';
import 'features/watchlist/presentation/watchlist_screen.dart';

/// Root Material 3 Android & iOS app for Smart Changelogs Explorer by flutter-lab.com.
class SmartChangelogsApp extends StatefulWidget {
  const SmartChangelogsApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<SmartChangelogsApp> createState() => _SmartChangelogsAppState();
}

class _SmartChangelogsAppState extends State<SmartChangelogsApp> {
  late final AppController _controller = widget.controller ?? AppController();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isDark = _controller.themeMode == ThemeMode.dark;

        return MaterialApp(
          title: ApiConfig.appName,
          debugShowCheckedModeBanner: false,
          themeMode: _controller.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: MotionTokens.brandSeedColor,
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: MotionTokens.brandSeedColor,
              brightness: Brightness.dark,
            ),
          ),
          home: Scaffold(
            appBar: AppBar(
              titleSpacing: 16,
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: MotionTokens.brandDarkSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Image.asset(
                      ApiConfig.logoAssetPath,
                      width: 22,
                      height: 22,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ApiConfig.appName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          ApiConfig.authorName,
                          style: TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ApiHealthRiveOrb(
                    sourceType: _controller.activeSource,
                    isScanning: _controller.isLoading,
                    size: 22,
                  ),
                ),
                IconButton(
                  tooltip:
                      isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                  onPressed: _controller.toggleTheme,
                  icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                ),
              ],
            ),
            body: IndexedStack(
              index: _currentIndex,
              children: [
                ExploreScreen(controller: _controller),
                WatchlistScreen(controller: _controller),
                ApiHealthScreen(controller: _controller),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) =>
                  setState(() => _currentIndex = index),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore),
                  label: 'Explore',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark_border),
                  selectedIcon: Icon(Icons.bookmark),
                  label: 'Watchlist',
                ),
                NavigationDestination(
                  icon: Icon(Icons.monitor_heart_outlined),
                  selectedIcon: Icon(Icons.monitor_heart),
                  label: 'API Health',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
