import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_scanner/utils/app_colors.dart';
import 'package:permission_scanner/services/app_providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Watch the loading progress provider
    final loadingProgress = ref.watch(loadingProgressProvider);

    return Scaffold(
      backgroundColor: colors.background,
      body: Stack(
        children: [
          // Main loading content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated App Icon
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.3),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        'asset/icon/Permission Scanner.png',
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // App Title
                Text(
                  'Permission Scanner',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: colors.textDark,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 4),

                // Company Attribution
                Text(
                  'by AHS Mobile Labs',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: colors.textLight,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Status Message - Animated with smooth transitions
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) =>
                      FadeTransition(opacity: animation, child: child),
                  child: Text(
                    loadingProgress.message,
                    key: ValueKey(loadingProgress.message),
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.textLight,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                // Progress Bar with Stage Indicator
                SizedBox(
                  width: 240,
                  child: Column(
                    children: [
                      // Stage Indicator (0-3)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(4, (index) {
                          final isCompleted = loadingProgress.stage > index;
                          final isActive = loadingProgress.stage == index;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isCompleted || isActive
                                  ? colors.primary
                                  : colors.divider,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 14),

                      // Progress Bar - Smooth animation
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: 0,
                          end: loadingProgress.percentage / 100,
                        ),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: value > 0 ? value : null,
                                  minHeight: 4,
                                  color: colors.primary,
                                  backgroundColor: colors.divider,
                                ),
                              ),
                              if (value > 0) ...[
                                const SizedBox(height: 10),
                                Text(
                                  '${(value * 100).toInt()}%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colors.textLight,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
