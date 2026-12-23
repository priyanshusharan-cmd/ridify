import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../services/config_service.dart';
import '../services/health_service.dart';
import '../services/token_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _carTranslationX;  // initialized in initState with safe default

  double _screenWidth = 0.0;
  double _screenHeight = 0.0;
  final List<double> _letterScreenX = [];
  double _textWidth = 0.0;

  // Guards against starting the animation before the image is decoded.
  bool _imageReady = false;

  // Backend health check, started immediately so it runs during the animation.
  Future<BackendStatus>? _backendCheck;
  BackendStatus? _backendStatus;
  bool _animationDone = false;

  static const String _appName = 'Ridify';
  static const String _carAsset = 'assets/splashScreenCar.png';

  // Font size scales with screen width, clamped between phone and desktop sizes.
  double get _fontSize => (_screenWidth * 0.22).clamp(60.0, 170.0);

  TextStyle _ridifyStyle(BuildContext context) => TextStyle(
    fontSize: _fontSize,
    fontWeight: FontWeight.bold,
    color: Theme.of(context).textTheme.bodyLarge?.color,
    fontFamily: 'Georgia',
    height: 1.0,
  );

  // Car faces RIGHT → bonnet (front/hood) is on the right side of the image.
  static const double _bonnetFraction = 0.85;

  // ── Fixed pixel gap between the bottom of the text and top of the
  // car image. This value never changes regardless of screen size or aspect ratio.
  static const double _gapBetweenTextAndCar = -75.0;

  @override
  void initState() {
    super.initState();

    // Fire off a background request to wake up the Render backend server.
    // This happens asynchronously and will NOT block the splash animation.
    _wakeBackendServer();
    _startBackendCheck();

    // ── CHANGE: Use a cubic Bézier that mimics a real car's acceleration
    // profile — a brief "pull-away" ease-in that transitions into a smooth,
    // decelerating glide. This gives the entrance a cinematic automotive feel
    // (as opposed to the symmetric easeOut which feels more digital/generic).
    //
    // Curve breakdown:
    //   • Starts slightly slow  (car "pulls away from rest")
    //   • Accelerates through the mid-point
    //   • Decelerates sharply at the end  (car "parks" precisely under the text)
    //
    // The slightly longer duration (2600 ms vs 2400 ms) gives the deceleration
    // phase extra room to breathe without making the overall animation feel slow.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2250),
    );

    // Safe default: keeps car off-screen left at value 0 until layout is ready.
    // This prevents LateInitializationError if build() fires before
    // didChangeDependencies has a chance to set the real screen-relative tween.
    _carTranslationX = AlwaysStoppedAnimation(0.0);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          setState(() => _animationDone = true);
          _proceedWhenBackendChecked();
        });
      }
    });

    // ── CHANGE: Precache the PNG so the GPU texture is resident before the
    // very first frame of the animation. We do this in initState so the load
    // starts as early as possible (before didChangeDependencies fires and
    // before the AnimationController begins).
    //
    // _startAnimationWhenReady() is called once both the image AND the layout
    // metrics are available, whichever arrives last.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheCarImage();
    });
  }

  /// Precaches [_carAsset] and sets [_imageReady] = true when done,
  /// then attempts to start the animation.
  Future<void> _precacheCarImage() async {
    // precacheImage resolves only after the image is fully decoded and
    // uploaded to the GPU — eliminating the first-frame pop-in.
    await precacheImage(const AssetImage(_carAsset), context);
    if (!mounted) return;
    setState(() => _imageReady = true);
    _startAnimationWhenReady();
  }

  /// Starts the controller only when BOTH the layout metrics AND the image
  /// are ready. Called from both didChangeDependencies and _precacheCarImage
  /// so whichever finishes last actually kicks off the animation.
  void _startAnimationWhenReady() {
    if (!_imageReady) return; // image not decoded yet
    if (_screenWidth == 0.0) return; // layout not measured yet
    if (_controller.isAnimating) return; // already running
    if (_controller.status == AnimationStatus.completed) return;
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.of(context).size;
    final newWidth = size.width;
    final newHeight = size.height;

    if (newWidth != _screenWidth || newHeight != _screenHeight) {
      _screenWidth = newWidth;
      _screenHeight = newHeight;

      // ── CHANGE: Replaced Curves.easeOut with a custom cubic that delivers
      // an automotive "pull-away and park" feel:
      //
      //   Cubic(0.25, 0.0, 0.15, 1.0)
      //   p1=(0.25, 0.00) → gentle initial torque (not an instant launch)
      //   p2=(0.15, 1.00) → aggressive late deceleration (precision stop)
      //
      // This matches how a well-engineered car actually accelerates from
      // standstill and glides to a halt — the hallmark of a premium feel.
      _carTranslationX = Tween<double>(begin: -_screenWidth, end: 0.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Cubic(0.25, 0.0, 0.15, 1.0),
        ),
      );
    }
    _computeLetterPositions();

    // ── CHANGE: Animation start is now gated by _startAnimationWhenReady()
    // instead of being fired unconditionally. This prevents the controller
    // from advancing even a single tick before the image texture is resident.
    _startAnimationWhenReady();
  }

  void _computeLetterPositions() {
    final painter = TextPainter(
      text: TextSpan(text: _appName, style: _ridifyStyle(context)),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: double.infinity);

    // Keep letter reveals aligned with the logo when wide fonts scale down.
    final scale = painter.width > _screenWidth ? _screenWidth / painter.width : 1.0;
    _textWidth = painter.width * scale;

    final double textLeftEdge = (_screenWidth - _textWidth) / 2.0;

    _letterScreenX.clear();
    for (int i = 0; i < _appName.length; i++) {
      final caretOffset = painter.getOffsetForCaret(
        TextPosition(offset: i),
        Rect.zero,
      );
      _letterScreenX.add(textLeftEdge + caretOffset.dx * scale);
    }
    painter.dispose();
  }

  double get _bonnetScreenX =>
      _carTranslationX.value + _screenWidth * _bonnetFraction;

  double _opacityFor(int index) {
    if (_letterScreenX.isEmpty) return 0.0;
    if (_controller.value >= 0.97) return 1.0;
    final double diff = _bonnetScreenX - _letterScreenX[index];
    return (diff / 25.0).clamp(0.0, 1.0);
  }

  Future<void> _checkSessionAndNavigate() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('user_name');
    final savedAge = prefs.getString('user_age');
    final savedEmail = prefs.getString('user_email');
    final savedIsAdmin = prefs.getBool('is_admin') ?? false;
    final savedVerificationStatus = prefs.getString('verification_status') ?? 'none';

    // An expired access token is fine: the first request renews it
    final hasToken = await TokenService.hasSession();

    final bool hasSession = savedName != null &&
        savedEmail != null &&
        savedAge != null &&
        hasToken;

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => hasSession
            ? HomeScreen(
                userName: savedName,
                userAge: savedAge,
                userEmail: savedEmail,
                isAdmin: savedIsAdmin,
                verificationStatus: savedVerificationStatus,
              )
            : const LoginScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  void _startBackendCheck() {
    _backendStatus = null;
    final check = HealthService().checkBackend();
    _backendCheck = check;
    check.then((status) {
      if (mounted && identical(check, _backendCheck)) {
        setState(() => _backendStatus = status);
      }
    });
  }

  /// Waits for the health check, then continues into the app or, if the
  /// backend is down, tells the user and lets them retry or carry on.
  Future<void> _proceedWhenBackendChecked() async {
    final status = await _backendCheck!;
    if (!mounted) return;
    if (status == BackendStatus.up) {
      _checkSessionAndNavigate();
      return;
    }
    final retry = await _showBackendDownDialog(status);
    if (!mounted) return;
    if (retry) {
      setState(_startBackendCheck);
      _proceedWhenBackendChecked();
    } else {
      _checkSessionAndNavigate();
    }
  }

  Future<bool> _showBackendDownDialog(BackendStatus status) async {
    final unreachable = status == BackendStatus.unreachable;
    final host = Uri.tryParse(kBaseUrl)?.host ?? kBaseUrl;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          unreachable ? Icons.cloud_off_rounded : Icons.warning_amber_rounded,
          color: unreachable ? Colors.red : Colors.amber,
          size: 36,
        ),
        title: Text(unreachable ? 'Server is down' : 'Server is having issues'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              unreachable
                  ? "Ridify can't reach its server right now, so rides, chat and live tracking won't work. Check your internet connection and try again in a minute."
                  : "The Ridify server is running but its database isn't responding, so rides and accounts may not load. Please try again in a minute.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              host,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Theme.of(ctx).hintColor),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continue anyway'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Sends a lightweight, non-blocking ping to the backend server.
  /// Since the backend is hosted on a free tier (e.g., Render), it might
  /// be asleep. Waking it up during the splash screen ensures it's ready
  /// by the time the user interacts with the app.
  void _wakeBackendServer() async {
    await ConfigService.fetchConfig();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ── Compute the vertical layout using fixed pixel sizes so the
    // gap between text and car is always exactly _gapBetweenTextAndCar pixels,
    // regardless of screen width or aspect ratio.
    //
    // Layout logic:
    //   carImageHeight  ≈ screenWidth * 0.45  (car fills full width, ~45% tall)
    //   textHeight      = fontSize             (height:1.0 means no extra line spacing)
    //   totalBlockHeight = textHeight + gap + carImageHeight
    //   blockTop        = (screenHeight - totalBlockHeight) / 2   ← centers the pair
    //   textTop         = blockTop
    //   carTop          = blockTop + textHeight + gap

    final double carImageHeight = _screenWidth * 0.45;
    final double textHeight = _fontSize;
    final double totalBlockHeight =
        textHeight + _gapBetweenTextAndCar + carImageHeight;
    final double blockTop = (_screenHeight - totalBlockHeight) / 2.0;
    final double textTop = blockTop;
    final double carTop = blockTop + textHeight + _gapBetweenTextAndCar;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            children: [
              // ── 1. "Ridify" — positioned at a fixed pixel top offset ──
              Positioned(
                top: textTop,
                left: 0,
                right: 0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < _appName.length; i++)
                        Opacity(
                          opacity: _opacityFor(i),
                          child: Text(_appName[i], style: _ridifyStyle(context)),
                        ),
                    ],
                  ),
                ),
              ),

              // ── 2. The Car — positioned directly below text with fixed gap ──
              Positioned(
                top: carTop,
                left: 0,
                right: 0,
                child: Transform.translate(
                  offset: Offset(_carTranslationX.value, 0),
                  child: SizedBox(
                    width: _screenWidth,
                    child: Image.asset(_carAsset, fit: BoxFit.contain),
                  ),
                ),
              ),

              // ── 3. Shown only if the animation finished before the backend answered ──
              if (_animationDone && _backendStatus == null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 48,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Connecting to server…',
                        style: TextStyle(color: Theme.of(context).hintColor),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
