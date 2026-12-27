import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/socket_service.dart';
import 'screens/root_screen.dart';
import 'services/health_service.dart';
import 'ui/toast.dart';
import 'ui/tokens.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final Set<String> navigatedRides = {};

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // User came back to the app from background
      _pingBackend();
      // Force socket reconnection in case connection was lost on mobile data
      SocketService().forceReconnect();
      // The connection can look alive while it missed events in the background
      SocketService().refreshListeners();
    }
  }

  void _pingBackend() {
    HealthService().pingServer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Ridify',
      theme: ridifyTheme(),
      // Larger text is welcome, up to the point where buttons stop fitting
      builder: (context, child) =>
          MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: ToastHost(child: child!)),
      home: RootScreen.page(),
    );
  }
}
