import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';
import '../core/feature_flags.dart';
import '../core/socket_service.dart';
import '../services/auth_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/refresh.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'admin_panel_screen.dart';
import 'root_screen.dart';

/// Who you are, getting verified, and leaving.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.userName = 'Unknown',
    this.userAge = '18',
    this.userEmail = '',
    this.isAdmin = false,
    this.verificationStatus = 'none',
    this.onVerificationStatusChanged,
    this.onProfileChanged,
  });
  final String userName, userAge, userEmail, verificationStatus;
  final bool isAdmin;
  final void Function(String)? onVerificationStatusChanged;
  final VoidCallback? onProfileChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late String _name = widget.userName, _age = widget.userAge, _status = widget.verificationStatus;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ProfileScreen old) {
    super.didUpdateWidget(old);
    if (widget.userName != old.userName) _name = widget.userName;
    if (widget.userAge != old.userAge) _age = widget.userAge;
    if (widget.verificationStatus != old.verificationStatus) _status = widget.verificationStatus;
  }

  void _setStatus(String status) {
    if (!mounted) return;
    setState(() => _status = status);
    widget.onVerificationStatusChanged?.call(status);
  }

  Future<void> _load() async {
    try {
      final data = await AuthService.getProfile(widget.userEmail);
      if (!mounted) return;
      setState(() {
        _name = data['name'] ?? _name;
        _age = data['age'] ?? _age;
      });
      _setStatus(data['verificationStatus'] ?? 'none');
      final p = await SharedPreferences.getInstance();
      await p.setString('verification_status', _status);
      await p.setString('user_name', _name);
      await p.setString('user_age', _age);
    } catch (e) {
      debugPrint('Profile did not load: $e');
    }
  }

  Future<void> _verify() async {
    final sent = await showSheet<bool>(context, builder: (_) => _VerifySheet(email: widget.userEmail));
    if (sent == true) {
      _setStatus('pending');
      if (mounted) Toast.good(context, 'Sent. You’ll get your tick once it’s approved');
    } else if (sent == false) {
      _load(); // it may have arrived even if the answer didn't
    }
  }

  Future<void> _edit({required bool name}) async {
    final value = await showSheet<String>(
      context,
      builder: (_) => _EditSheet(
        title: name ? 'Your name' : 'Your age',
        label: name ? 'Name' : 'Age',
        icon: name ? Ic.user : Ic.cake,
        value: name ? _name : _age,
        number: !name,
        save: (v) async {
          final u = await AuthService.updateProfile(widget.userEmail, name: name ? v : null, age: name ? null : v);
          return (name ? u['name'] : u['age'])?.toString() ?? v;
        },
      ),
    );
    if (value == null || !mounted) return;
    setState(() => name ? _name = value : _age = value);
    final p = await SharedPreferences.getInstance();
    await p.setString(name ? 'user_name' : 'user_age', value);
    widget.onProfileChanged?.call();
  }

  Future<void> _password() async {
    final done = await showSheet<bool>(context, builder: (_) => const _PasswordSheet());
    if (done == true && mounted) Toast.good(context, 'Password changed');
  }

  Future<void> _logOut() async {
    if (!await confirm(context, title: 'Log out?', text: 'You can log back in any time.', yes: 'Log out') || !mounted) {
      return;
    }
    setState(() => _leaving = true);
    await AuthService.logout();
    await AuthService.clearSavedProfile();
    SocketService().dispose();
    RootScreen.signedOut();
  }

  Future<void> _delete() async {
    final yes = await confirm(
      context,
      title: 'Delete your account?',
      text: 'Your profile and all your ride history are deleted for good. This can’t be undone.',
      yes: 'Delete account',
      no: 'Keep my account',
      danger: true,
    );
    if (!yes || !mounted) return;
    setState(() => _leaving = true);
    try {
      await AuthService.deleteAccount(widget.userEmail);
      await AuthService.clearSavedProfile();
      SocketService().dispose();
      RootScreen.signedOut();
      if (mounted) Toast.say(context, 'Your account is deleted');
    } catch (e) {
      debugPrint('Delete account: $e');
      if (!mounted) return;
      setState(() => _leaving = false);
      Toast.bad(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, top = MediaQuery.paddingOf(context).top;
    return RefreshPage(
      onRefresh: _load,
      what: 'changes',
      top: top,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(20, top + 24, 20, 20),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Avatar(_name, size: 76),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          _name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: T.heading.copyWith(color: c.ink),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Swap(
                        alignment: Alignment.centerLeft,
                        child: switch (_status) {
                          'verified' => Row(
                            key: const ValueKey('yes'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Tick(size: 18),
                              const SizedBox(width: 7),
                              Text('Verified', style: T.of(16, 700, color: c.go)),
                            ],
                          ),
                          'pending' => const Pill('Waiting for approval', key: ValueKey('wait'), icon: Ic.clock),
                          _ =>
                            FeatureFlags.showVerifyAccountButton
                                ? RButton(
                                    'Get verified',
                                    key: const ValueKey('no'),
                                    look: Look.quiet,
                                    height: 44,
                                    fontSize: 15,
                                    expand: false,
                                    onTap: _verify,
                                  )
                                : const SizedBox.shrink(),
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 20),
          sliver: SliverList.list(
            children: [
              RList(
                children: [
                  _Field(Ic.user, 'Name', _name, onTap: () => _edit(name: true)),
                  _Field(Ic.cake, 'Age', _age.isEmpty ? 'Not set' : _age, onTap: () => _edit(name: false)),
                  _Field(Ic.mail, 'Email', widget.userEmail),
                  _Field(Ic.lock, 'Password', '••••••••', onTap: _password),
                ],
              ),
              const SizedBox(height: 12),
              RList(
                children: [
                  if (widget.isAdmin)
                    _Action(
                      Ic.shield,
                      'Admin panel',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPanelScreen())),
                    ),
                  _Action(Ic.logout, 'Log out', busy: _leaving, onTap: _logOut),
                  _Action(Ic.trash, 'Delete account', danger: true, onTap: _delete),
                ],
              ),
              if (FeatureFlags.showCreditsFooter)
                Pressable(
                  onTap: () => launchUrl(Uri.parse('https://github.com/priyanshusharan-cmd/ridify')),
                  child: SizedBox(
                    height: 56,
                    child: Center(
                      child: Text('Made by Priyanshu Sharan', style: T.note.copyWith(color: c.sub)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.icon, this.label, this.value, {this.onTap});
  final Ic icon;
  final String label, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 70),
      child: Row(
        children: [
          RIcon(icon, size: 22, color: c.sub),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: T.small.copyWith(color: c.sub)),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.of(17, 650, color: c.ink, height: 1.3),
                ),
              ],
            ),
          ),
          if (onTap != null) RIcon(Ic.edit, size: 19, color: c.sub),
        ],
      ),
    );
    return onTap == null ? MergeSemantics(child: row) : Pressable(onTap: onTap, scale: .99, child: row);
  }
}

class _Action extends StatelessWidget {
  const _Action(this.icon, this.text, {required this.onTap, this.danger = false, this.busy = false});
  final Ic icon;
  final String text;
  final VoidCallback onTap;
  final bool danger, busy;

  @override
  Widget build(BuildContext context) {
    final c = context.c, ink = danger ? c.bad : c.ink;
    return Pressable(
      onTap: busy ? null : onTap,
      scale: .99,
      child: SizedBox(
        height: 62,
        child: Row(
          children: [
            RIcon(icon, size: 22, color: ink),
            const SizedBox(width: 16),
            Expanded(
              child: Text(text, style: T.of(17, 650, color: ink)),
            ),
            if (busy) const Dots(size: 6) else if (!danger) RIcon(Ic.right, size: 18, color: c.sub, weight: 2.2),
          ],
        ),
      ),
    );
  }
}

/// Changes one thing. Stays open and says why if it can't be saved.
class _EditSheet extends StatefulWidget {
  const _EditSheet({
    required this.title,
    required this.label,
    required this.icon,
    required this.value,
    required this.number,
    required this.save,
  });
  final String title, label, value;
  final Ic icon;
  final bool number;
  final Future<String> Function(String) save;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _text = TextEditingController(text: widget.value);
  final _focus = FocusNode();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _focus.requestFocus() : null);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = _text.text.trim();
    if (v.isEmpty) return Toast.bad(context, 'This can’t be empty.');
    if (v == widget.value) return Navigator.pop(context);
    setState(() => _busy = true);
    try {
      final saved = await widget.save(v);
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      Toast.bad(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(widget.title, style: T.heading.copyWith(color: context.c.ink)),
      const SizedBox(height: 18),
      RField(
        label: widget.label,
        icon: widget.icon,
        controller: _text,
        focus: _focus,
        maxLength: widget.number ? 3 : kMaxFieldLength,
        keyboard: widget.number ? TextInputType.number : TextInputType.name,
        capitals: widget.number ? TextCapitalization.none : TextCapitalization.words,
        formatters: widget.number ? [FilteringTextInputFormatter.digitsOnly] : null,
        action: TextInputAction.done,
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: 16),
      RButton('Save', busy: _busy, onTap: _save),
    ],
  );
}

class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet();
  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _old = TextEditingController(), _new = TextEditingController(), _newAt = FocusNode();
  bool _busy = false, _hide = true;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _newAt.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final a = _old.text.trim(), b = _new.text.trim();
    if (a.isEmpty) return Toast.bad(context, 'Type your current password.');
    if (b.length < 8) return Toast.bad(context, 'Use a new password of at least 8 characters.');
    setState(() => _busy = true);
    try {
      await AuthService.changePassword(a, b);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      Toast.bad(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => AutofillGroup(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Change password', style: T.heading.copyWith(color: context.c.ink)),
        const SizedBox(height: 18),
        RField(
          label: 'Current password',
          icon: Ic.lock,
          controller: _old,
          hidden: _hide,
          maxLength: kMaxFieldLength,
          autofill: const [AutofillHints.password],
          next: _newAt,
        ),
        const SizedBox(height: 10),
        RField(
          label: 'New password',
          icon: Ic.key,
          controller: _new,
          focus: _newAt,
          hidden: _hide,
          hint: 'At least 8 characters',
          maxLength: kMaxFieldLength,
          autofill: const [AutofillHints.newPassword],
          action: TextInputAction.done,
          onSubmitted: (_) => _save(),
          trailing: Pressable(
            label: _hide ? 'Show passwords' : 'Hide passwords',
            onTap: () => setState(() => _hide = !_hide),
            child: SizedBox.square(
              dimension: 44,
              child: Center(child: RIcon(_hide ? Ic.eye : Ic.eyeoff, size: 21, color: context.c.sub)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        RButton('Change password', busy: _busy, onTap: _save),
      ],
    ),
  );
}

/// Choose a photo of an ID, look at it, then send it. Gives back true when it
/// arrived and false when it isn't sure.
class _VerifySheet extends StatefulWidget {
  const _VerifySheet({required this.email});
  final String email;
  @override
  State<_VerifySheet> createState() => _VerifySheetState();
}

class _VerifySheetState extends State<_VerifySheet> {
  Uint8List? _photo;
  bool _busy = false;

  Future<void> _choose() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1200);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (mounted) setState(() => _photo = bytes);
    } catch (e) {
      debugPrint('Photo: $e');
      if (mounted) Toast.bad(context, 'Couldn’t open that photo. Try another one.');
    }
  }

  Future<void> _send() async {
    if (_photo == null) return _choose();
    setState(() => _busy = true);
    try {
      await AuthService.uploadIdForVerification(widget.email, base64Encode(_photo!), widget.email);
      final p = await SharedPreferences.getInstance();
      await p.setString('verification_status', 'pending');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Verify: $e');
      if (!mounted) return;
      Toast.bad(context, e.toString());
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Get verified', style: T.heading.copyWith(color: c.ink)),
        const SizedBox(height: 7),
        Text(
          'Send a clear photo of a valid government ID. Once an admin approves it, people see a green tick next to your name.',
          style: T.of(16, 450, color: c.sub, height: 1.4),
        ),
        const SizedBox(height: 18),
        Pressable(
          onTap: _busy ? null : _choose,
          radius: Corner.card,
          scale: .985,
          label: _photo == null ? 'Choose a photo' : 'Choose another photo',
          child: CustomPaint(
            foregroundPainter: _photo == null ? _Dashes(c.sub) : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Corner.card),
              child: Container(
                height: 176,
                color: c.soft,
                child: Swap(
                  child: _photo == null
                      ? Column(
                          key: const ValueKey('none'),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            RIcon(Ic.image, size: 30, color: c.ink),
                            const SizedBox(height: 12),
                            Text('Choose a photo', style: T.strong.copyWith(color: c.ink)),
                            Text('From your gallery', style: T.note.copyWith(color: c.sub)),
                          ],
                        )
                      : Image.memory(
                          _photo!,
                          key: ValueKey(_photo.hashCode),
                          width: double.infinity,
                          height: 176,
                          fit: BoxFit.cover,
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            RIcon(Ic.check, size: 17, color: c.go, weight: 2.5),
            const SizedBox(width: 10),
            Expanded(
              child: Text('All four corners visible, text easy to read', style: T.of(15, 600, color: c.ink)),
            ),
          ],
        ),
        const SizedBox(height: 18),
        RButton(_photo == null ? 'Choose a photo' : 'Send for approval', busy: _busy, onTap: _send),
        const SizedBox(height: 10),
        RButton('Not now', look: Look.outline, onTap: _busy ? null : () => Navigator.pop(context)),
      ],
    );
  }
}

/// A dashed outline: something goes here.
class _Dashes extends CustomPainter {
  _Dashes(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final edge = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(.75), const Radius.circular(Corner.card)));
    for (final m in edge.computeMetrics()) {
      final step = m.length / (m.length / 8).round();
      for (var d = 0.0; d < m.length - .1; d += step) {
        canvas.drawPath(m.extractPath(d, d + step * .6), line);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
