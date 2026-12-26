import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = AppStore(prefs);
  runApp(TnutApp(store: store));
}

class TnutApp extends StatelessWidget {
  final AppStore store;

  const TnutApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TNUT Portal',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: ListenableBuilder(
        listenable: store,
        builder: (context, _) => store.isLoggedIn
            ? HomeShell(store: store)
            : AuthScreen(store: store),
      ),
    );
  }
}
