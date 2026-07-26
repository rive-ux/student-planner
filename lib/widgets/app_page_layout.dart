import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

class AppPageLayout extends StatelessWidget {
  const AppPageLayout({    super.key,
    required this.title,
    required this.body,
    this.onBack,
    this.trailing,
    this.drawer,
    this.floatingActionButton,
    this.headerAvatar,
  });

  final String title;
  final Widget body;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? drawer;
  final Widget? floatingActionButton;
  final Widget? headerAvatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      drawer: drawer,
      floatingActionButton: floatingActionButton,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
              top: 50,
              left: 20,
              right: 20,
              bottom: 30,
            ),
            decoration: BoxDecoration(
              color: AppTheme.headerBackground(context),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    if (onBack != null)
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: onBack,
                      )
                    else if (drawer != null)
                      Builder(
                        builder: (context) => IconButton(
                          icon: const Icon(Icons.menu, color: Colors.white),
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                      )
                    else
                      const SizedBox(width: 48),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    trailing ?? const SizedBox(width: 48),
                  ],
                ),
                if (headerAvatar != null) ...[
                  const SizedBox(height: 16),
                  headerAvatar!,
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: theme.scaffoldBackgroundColor,
              child: body,
            ),
          ),
        ],
      ),
    );
  }
}
