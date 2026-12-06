import 'package:material_ui/material_ui.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bottomOffset = (constraints.maxHeight * 0.24).clamp(
            120.0,
            260.0,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/splash/splash_screen_full.png',
                fit: BoxFit.cover,
              ),
              Positioned(
                bottom: bottomOffset,
                left: 0,
                right: 0,
                child: Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
