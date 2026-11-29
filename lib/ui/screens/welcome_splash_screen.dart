import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screen 1: Onboarding splash screen explaining SplitSplit UZS tracking.
/// Pressing "Enter App" saves the first-launch flag in SharedPreferences.
/// Owned by Member 1 (Komil Qodirov).
class WelcomeSplashScreen extends StatefulWidget {
  static const String routePath = '/welcome';
  static const String launchFlagKey = 'splitsplit_launched_v1';

  final VoidCallback? onEnterApp;

  const WelcomeSplashScreen({super.key, this.onEnterApp});

  @override
  State<WelcomeSplashScreen> createState() => _WelcomeSplashScreenState();
}

class _WelcomeSplashScreenState extends State<WelcomeSplashScreen> {
  bool _hasSavedLaunchFlag = false;

  Future<void> _handleEnterApp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(WelcomeSplashScreen.launchFlagKey, true);

    if (!mounted) return;
    setState(() {
      _hasSavedLaunchFlag = true;
    });

    if (widget.onEnterApp != null) {
      widget.onEnterApp!();
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.go('/groups');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Welcome to SplitSplit! Launch flag saved.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SplitSplit (RoomSplit)'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Icon(
                Icons.apartment_rounded,
                size: 80,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                'SplitSplit',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Shared Apartment Expense Tracker in Uzbek Soums (UZS) for Tashkent University Roommates',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 28),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        leading: Icon(Icons.group_outlined),
                        title: Text('Apartment Groups'),
                        subtitle: Text('Organize flats, roommates, and monthly UZS budgets.'),
                        contentPadding: EdgeInsets.zero,
                      ),
                      ListTile(
                        leading: Icon(Icons.calculate_outlined),
                        title: Text('Equal Split in UZS'),
                        subtitle: Text('Split groceries, utilities, and rent fairly in soums.'),
                        contentPadding: EdgeInsets.zero,
                      ),
                      ListTile(
                        leading: Icon(Icons.check_circle_outline),
                        title: Text('Easy Settle Up'),
                        subtitle: Text('Track net balances and record cash, Click, or Payme repayments.'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _handleEnterApp,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14.0),
                  child: Text('Enter App'),
                ),
              ),
              if (_hasSavedLaunchFlag) ...[
                const SizedBox(height: 12),
                Text(
                  'Launch flag saved to SharedPreferences',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                      ),
                ),
              ],
            ],
          ),
        ),
        ),
      ),
    );
  }
}
