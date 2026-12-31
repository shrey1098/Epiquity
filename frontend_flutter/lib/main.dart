import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/api.dart';
import 'core/app_state.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/sign_in_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Anek Devanagari'], await rootBundle.loadString('fonts/OFL.txt'));
  });
  runApp(EpiquityApp(await AppState.load(Api())));
}

class EpiquityApp extends StatelessWidget {
  const EpiquityApp(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: Builder(
          builder: (context) {
            final signedIn = context.app.signedIn;
            return MaterialApp(
              // Signing in or out starts again from a clean first screen
              key: ValueKey(signedIn),
              title: 'Epiquity',
              debugShowCheckedModeBanner: false,
              theme: themeFor(Brightness.light),
              darkTheme: themeFor(Brightness.dark),
              home: signedIn ? const HomeScreen() : const WelcomeScreen(),
            );
          },
        ),
      );
}
