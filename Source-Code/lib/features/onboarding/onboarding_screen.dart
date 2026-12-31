import 'package:flutter/material.dart';

import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/core/widgets/notifyloop_logo.dart';
import 'package:notifyloop/features/bookings/notifyloop_screen.dart';
import 'package:notifyloop/services/onboarding_store.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final OnboardingStore _store = OnboardingStore();
  int _currentPage = 0;
  bool _finishing = false;

  static const _pages = [
    _OnboardingContent(
      title: 'Every booking, beautifully in one place.',
      description: 'Keep clients, event details, venues and dates together in one calm workspace.',
      icon: Icons.calendar_month_rounded,
      badgeIcon: Icons.event_available_rounded,
    ),
    _OnboardingContent(
      title: "Know what's paid and what's due.",
      description: 'Track deposits and payments, then see each booking balance at a glance.',
      icon: Icons.account_balance_wallet_rounded,
      badgeIcon: Icons.check_rounded,
    ),
    _OnboardingContent(
      title: 'Never miss a celebration or a due date.',
      description:
          'Set a reminder for the moments and payment deadlines that matter.',
      icon: Icons.notifications_active_rounded,
      badgeIcon: Icons.celebration_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    await _store.markCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const NotifyloopScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: child,
            ),
      ),
    );
  }

  void _nextPage() {
    if (_currentPage == _pages.length - 1) {
      _finishOnboarding();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.background,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
        child: Column(
          children: [
            Row(
              children: [
                const NotifyloopLogo(size: 38),
                const SizedBox(width: 10),
                Text(
                  'notifyloop',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.4,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _finishing ? null : _finishOnboarding,
                  child: const Text('Skip'),
                ),
              ],
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) =>
                    _OnboardingPage(content: _pages[index]),
              ),
            ),
            Row(
              children: [
                Row(
                  children: List.generate(
                    _pages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      width: index == _currentPage ? 24 : 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: index == _currentPage
                            ? AppTheme.purple
                            : AppTheme.purple.withValues(alpha: .20),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _finishing ? null : _nextPage,
                  icon: Icon(
                    _currentPage == _pages.length - 1
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                  ),
                  label: Text(
                    _currentPage == _pages.length - 1 ? 'Get started' : 'Next',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _OnboardingContent {
  const _OnboardingContent({
    required this.title,
    required this.description,
    required this.icon,
    required this.badgeIcon,
  });

  final String title;
  final String description;
  final IconData icon;
  final IconData badgeIcon;
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.content});

  final _OnboardingContent content;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _OnboardingArtwork(
              icon: content.icon,
              badgeIcon: content.badgeIcon,
            ),
            const SizedBox(height: 36),
            Text(
              content.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppTheme.navy,
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -.6,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              content.description,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppTheme.muted, height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OnboardingArtwork extends StatelessWidget {
  const _OnboardingArtwork({required this.icon, required this.badgeIcon});

  final IconData icon;
  final IconData badgeIcon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 210,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          width: 176,
          height: 176,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.navy, AppTheme.purple],
            ),
            borderRadius: BorderRadius.circular(48),
            boxShadow: AppTheme.softShadow,
          ),
          child: Icon(icon, color: Colors.white, size: 76),
        ),
        Positioned(
          top: 18,
          right: 12,
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(badgeIcon, color: AppTheme.purple, size: 23),
          ),
        ),
        Positioned(
          bottom: 16,
          left: 8,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.pink,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ),
      ],
    ),
  );
}
