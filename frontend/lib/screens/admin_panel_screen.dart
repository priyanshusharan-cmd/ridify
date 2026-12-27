import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/ride_view.dart';
import '../core/socket_service.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/refresh.dart';
import '../ui/route_art.dart';
import '../ui/soft_list.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';

/// Looking after Ridify: numbers, people, rides and IDs to check.
class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});
  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  int _tab = 0;
  final _opened = {0};

  void _go(int i) => setState(() => _opened.add(_tab = i));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const TopBar(title: 'Admin'),
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
          child: Choice<int>(
            height: 64,
            options: const {0: 'Overview', 1: 'Users', 2: 'Rides', 3: 'Verify'},
            icons: const {0: Ic.dash, 1: Ic.users, 2: Ic.car, 3: Ic.shield},
            value: _tab,
            onChanged: _go,
          ),
        ),
        Expanded(
          // Each part keeps its place and only loads once it is opened
          child: IndexedStack(
            index: _tab,
            children: [
              for (final (i, w) in [
                _Overview(onUsers: () => _go(1)),
                const _Users(),
                const _Rides(),
                const _Checks(),
              ].indexed)
                _opened.contains(i) ? TickerMode(enabled: i == _tab, child: w) : const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    ),
  );
}

String _date(Object? iso) {
  final t = DateTime.tryParse('$iso')?.toLocal();
  return t == null ? '' : dayLabel(t).replaceFirst(RegExp(r'^\w{3} (?=\d)'), '');
}

/// "4 Jun 2026"
String _dateAndYear(Object? iso) {
  final t = DateTime.tryParse('$iso')?.toLocal();
  return t == null ? '' : '${_date(iso)}${RegExp(r'^\d').hasMatch(_date(iso)) ? ' ${t.year}' : ''}';
}

String _moment(Object? iso) {
  final t = DateTime.tryParse('$iso')?.toLocal();
  return t == null ? '' : '${dayLabel(t)} at ${clockLabel(t)}';
}

Future<void> _openId(BuildContext context, Object? url) async {
  final u = Uri.tryParse('${url ?? ''}');
  if (u == null || !u.hasScheme) return Toast.bad(context, 'There’s no ID photo for this person.');
  await launchUrl(u, mode: LaunchMode.externalApplication);
}

/// Loading, failed or the real thing.
class _Page extends StatelessWidget {
  const _Page({
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.slivers,
    this.what = 'changes',
  });
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;
  final List<Widget> slivers;
  final String what;

  @override
  Widget build(BuildContext context) => RefreshPage(
    onRefresh: onRefresh,
    what: what,
    slivers: [
      if (error != null)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Blank(
              icon: Ic.cloudoff,
              title: 'Couldn’t load this',
              text: error!,
              action: 'Try again',
              onAction: onRefresh,
            ),
          ),
        )
      else if (loading)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: kGutter),
          sliver: SliverList.list(
            children: [
              for (var i = 0; i < 4; i++)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Bone(height: 84, radius: Corner.card),
                ),
            ],
          ),
        )
      else
        ...slivers,
      SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 24)),
    ],
  );
}

// ── Overview ────────────────────────────────────────────────────────────────

class _Overview extends StatefulWidget {
  const _Overview({required this.onUsers});
  final VoidCallback onUsers;
  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  Map<String, dynamic>? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    SocketService().on('all_rides_wiped', _wiped);
    _load();
  }

  @override
  void dispose() {
    SocketService().off('all_rides_wiped', _wiped);
    super.dispose();
  }

  void _wiped(dynamic _) => _load();

  Future<void> _load() async {
    try {
      final s = await AdminService.getStats();
      if (mounted) {
        setState(() {
          _stats = s;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _stats == null ? 'Check your internet and try again.' : null);
    }
  }

  Future<void> _wipe({required bool users}) async {
    final yes = await confirm(
      context,
      title: users ? 'Delete all users?' : 'Delete all rides?',
      text: users
          ? 'Every account except yours is deleted for good, with all of its rides. This can’t be undone.'
          : 'Every ride, past and upcoming, is deleted for good. This can’t be undone.',
      yes: users ? 'Delete every user' : 'Delete every ride',
      no: 'Keep them',
      danger: true,
    );
    if (!yes || !mounted) return;
    try {
      users ? await AuthService.adminDeleteAllUsers('') : await AdminService.wipeAllRides();
      if (!mounted) return;
      Toast.good(context, users ? 'All other users are deleted' : 'All rides are deleted');
      _load();
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, users = _stats?['users'] as Map? ?? const {}, rides = _stats?['rides'] as Map? ?? const {};
    int n(Object? v) => (v as num?)?.toInt() ?? 0;
    const blue = Color(0xFF2F6BFF);
    final kinds = [
      ('Available', n(rides['available']), c.ink),
      ('Accepted', n(rides['accepted']), const Color(0xFF8A8A8A)),
      ('Full', n(rides['full']), const Color(0xFFBDBDBD)),
      ('Started', n(rides['started']), blue),
      ('Completed', n(rides['completed']), c.go),
      ('Cancelled', n(rides['cancelled']), c.bad),
    ];
    final recent = (users['recent'] as List? ?? const []).whereType<Map>().take(3).toList();
    return _Page(
      loading: _stats == null,
      error: _error,
      onRefresh: _load,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: kGutter),
          sliver: SliverList.list(
            children: [
              RCard(
                padding: const EdgeInsets.fromLTRB(18, 15, 10, 15),
                child: Row(
                  children: [
                    Expanded(child: _Count('Users', '${n(users['total'])}')),
                    Expanded(child: _Count('Rides', '${n(rides['total'])}')),
                    Expanded(child: _Count('Active', '${n(rides['active'])}')),
                    Expanded(child: _Count('Done', '${n(rides['completed'])}')),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              RCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ride breakdown', style: T.strong.copyWith(color: c.ink)),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: SizedBox(
                        height: 14,
                        child: n(rides['total']) == 0
                            ? ColoredBox(color: c.line, child: const SizedBox.expand())
                            : Row(
                                children: [
                                  for (final (i, k) in kinds.where((k) => k.$2 > 0).indexed) ...[
                                    if (i > 0) const SizedBox(width: 2),
                                    Expanded(
                                      flex: k.$2,
                                      child: ColoredBox(color: k.$3, child: const SizedBox.expand()),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < 6; i += 2)
                      SizedBox(
                        height: 34,
                        child: Row(
                          children: [
                            for (final (j, k) in [kinds[i], kinds[i + 1]].indexed) ...[
                              if (j > 0) const SizedBox(width: 26),
                              Expanded(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(color: k.$3, borderRadius: BorderRadius.circular(3)),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(k.$1, style: T.note.copyWith(color: c.ink)),
                                    ),
                                    Text('${k.$2}', style: T.of(15, 700, color: c.ink, figures: true)),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (recent.isNotEmpty) ...[
                RCard(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('Newest users', style: T.strong.copyWith(color: c.ink)),
                          ),
                          Pressable(
                            onTap: widget.onUsers,
                            child: SizedBox(
                              height: 44,
                              child: Center(
                                child: Text(
                                  'See all',
                                  style: T.of(15, 700, color: c.ink).copyWith(decoration: TextDecoration.underline),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      for (final u in recent)
                        PersonRow(
                          name: '${u['name'] ?? 'Unknown'}',
                          verified: u['verificationStatus'] == 'verified',
                          detail: '${u['email'] ?? ''}',
                          avatar: 40,
                          height: 62,
                          trailing: Text(_date(u['createdAt']), style: T.small.copyWith(color: c.sub)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const _SignUps(),
              const SizedBox(height: 12),
              RCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Danger zone', style: T.strong.copyWith(color: c.ink)),
                    Text('These can’t be undone.', style: T.note.copyWith(color: c.sub)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: RButton(
                            'Delete all users',
                            look: Look.danger,
                            height: 52,
                            fontSize: 15,
                            onTap: () => _wipe(users: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RButton(
                            'Delete all rides',
                            look: Look.danger,
                            height: 52,
                            fontSize: 15,
                            onTap: () => _wipe(users: false),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Which email domains may sign up.
class _SignUps extends StatefulWidget {
  const _SignUps();
  @override
  State<_SignUps> createState() => _SignUpsState();
}

class _SignUpsState extends State<_SignUps> {
  static final _domain = RegExp(r'^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$');
  final _text = TextEditingController();
  bool _on = false, _loaded = false, _failed = false, _saving = false;
  List<String> _domains = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _take(Map<String, dynamic> d) {
    _on = d['enabled'] == true;
    _domains = List<String>.from(d['domains'] ?? const []);
  }

  Future<void> _load() async {
    try {
      final d = await AdminService.getSignupDomains();
      if (!mounted) return;
      setState(() {
        _take(d);
        _loaded = true;
        _failed = false;
      });
    } catch (e) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Shows the change at once, keeps what the server made of it, and goes back
  /// if it didn't work.
  Future<void> _save({bool? on, List<String>? domains}) async {
    final wasOn = _on, were = _domains;
    setState(() {
      _saving = true;
      _on = on ?? _on;
      _domains = domains ?? _domains;
    });
    try {
      final d = await AdminService.updateSignupDomains(enabled: on, domains: domains);
      if (mounted) setState(() => _take(d));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _on = wasOn;
        _domains = were;
      });
      Toast.bad(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Takes "bmsc.ac.in", "@bmsc.ac.in" or "someone@bmsc.ac.in".
  static String? _clean(String s) {
    var d = s.trim().toLowerCase();
    if (d.contains('@')) d = d.substring(d.lastIndexOf('@') + 1);
    while (d.endsWith('.')) {
      d = d.substring(0, d.length - 1);
    }
    return _domain.hasMatch(d) ? d : null;
  }

  void _add() {
    final more = <String>[];
    for (final part in _text.text.split(RegExp(r'[\s,;]+')).where((p) => p.isNotEmpty)) {
      final d = _clean(part);
      if (d == null) return Toast.bad(context, '“$part” isn’t an email domain. Try something like college.edu');
      if (!_domains.contains(d) && !more.contains(d)) more.add(d);
    }
    _text.clear();
    if (more.isNotEmpty) _save(domains: [..._domains, ...more]);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (!_loaded) {
      return _failed
          ? RCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text('Sign-up rules didn’t load', style: T.body.copyWith(color: c.ink)),
                  ),
                  RButton('Try again', look: Look.quiet, height: 44, fontSize: 15, expand: false, onTap: _load),
                ],
              ),
            )
          : const Bone(height: 120, radius: Corner.card);
    }
    return RCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Restrict new sign-ups', style: T.strong.copyWith(color: c.ink)),
              ),
              if (_saving) const Padding(padding: EdgeInsets.only(right: 10), child: Dots(size: 5)),
              Semantics(
                label: 'Restrict new sign-ups',
                child: Switch(
                  value: _on,
                  onChanged: _saving ? null : (v) => _save(on: v),
                ),
              ),
            ],
          ),
          Text(
            !_on
                ? 'Off. Anyone can sign up with any email.'
                : _domains.isEmpty
                ? 'Add a domain to start. Until then anyone can still sign up.'
                : 'Only new sign-ups from these domains are allowed. Existing accounts can still log in.',
            style: T.note.copyWith(color: c.sub),
          ),
          if (_domains.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in _domains)
                  Container(
                    height: 44,
                    padding: const EdgeInsets.only(left: 15),
                    decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(22)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '@$d',
                            overflow: TextOverflow.ellipsis,
                            style: T.of(15, 650, color: c.ink),
                          ),
                        ),
                        Pressable(
                          onTap: _saving ? null : () => _save(domains: [..._domains]..remove(d)),
                          label: 'Remove $d',
                          child: SizedBox.square(
                            dimension: 42,
                            child: Center(child: RIcon(Ic.close, size: 15, color: c.sub, weight: 2.3)),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: RField(
                  label: 'Add a domain',
                  icon: Ic.at,
                  controller: _text,
                  hint: 'college.edu',
                  keyboard: TextInputType.url,
                  action: TextInputAction.done,
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 10),
              RButton('Add', height: 62, expand: false, onTap: _saving ? null : _add),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Lists with a search box and pages ───────────────────────────────────────

class _Search extends StatefulWidget {
  const _Search({required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;
  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  final _text = TextEditingController();
  Timer? _wait;

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String s) {
    _wait?.cancel();
    setState(() {});
    _wait = Timer(const Duration(milliseconds: 400), () => widget.onChanged(s.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 58,
      decoration: BoxDecoration(
        border: Border.all(color: c.line, width: 1.5),
        borderRadius: BorderRadius.circular(Corner.control),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Center(child: RIcon(Ic.search, size: 20, color: c.sub)),
          ),
          Expanded(
            child: TextField(
              controller: _text,
              onChanged: _typed,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              onTapOutside: (_) {},
              onTapUpOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              style: T.of(17, 550, color: c.ink),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: T.of(17, 450, color: c.sub),
              ),
            ),
          ),
          if (_text.text.isNotEmpty)
            Pressable(
              onTap: () {
                _text.clear();
                _typed('');
              },
              label: 'Clear',
              child: SizedBox.square(
                dimension: 50,
                child: Center(child: RIcon(Ic.close, size: 18, color: c.sub)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pages extends StatelessWidget {
  const _Pages({required this.page, required this.pages, required this.onGo});
  final int page, pages;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) => pages < 2
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoundButton(
                Ic.back,
                label: 'Previous page',
                onTap: page > 1 ? () => onGo(page - 1) : null,
                ink: page > 1 ? null : context.c.lineStrong,
              ),
              SizedBox(
                width: 130,
                child: Text(
                  'Page $page of $pages',
                  textAlign: TextAlign.center,
                  style: T.of(15, 650, color: context.c.ink),
                ),
              ),
              RoundButton(
                Ic.fwd,
                label: 'Next page',
                onTap: page < pages ? () => onGo(page + 1) : null,
                ink: page < pages ? null : context.c.lineStrong,
              ),
            ],
          ),
        );
}

// ── Users ───────────────────────────────────────────────────────────────────

class _Users extends StatefulWidget {
  const _Users();
  @override
  State<_Users> createState() => _UsersState();
}

class _UsersState extends State<_Users> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String? _error;
  String _find = '';
  int _page = 1, _pages = 1, _turn = 0;
  final _picked = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int? page}) async {
    final turn = ++_turn;
    try {
      final d = await AdminService.getAllUsers(search: _find, page: page ?? _page);
      if (!mounted || turn != _turn) return;
      setState(() {
        _users = [for (final u in d['users'] as List? ?? const []) Map<String, dynamic>.from(u as Map)];
        _page = d['pagination']?['page'] ?? 1;
        _pages = d['pagination']?['pages'] ?? 1;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted && turn == _turn) setState(() => _error = 'Check your internet and try again.');
    }
  }

  void _pick(String id) {
    HapticFeedback.selectionClick();
    setState(() => _picked.contains(id) ? _picked.remove(id) : _picked.add(id));
  }

  Future<void> _deletePicked() async {
    final n = _picked.length, who = n == 1 ? '1 user' : '$n users';
    if (!await confirm(
          context,
          title: 'Delete $who?',
          text: 'Their accounts and rides are deleted for good. This can’t be undone.',
          yes: 'Delete $who',
          danger: true,
        ) ||
        !mounted) {
      return;
    }
    try {
      await AdminService.bulkDeleteUsers(_picked.toList());
      if (!mounted) return;
      Toast.good(context, n == 1 ? 'User deleted' : '$n users deleted');
      setState(_picked.clear);
      _load();
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    }
  }

  Future<void> _open(Map<String, dynamic> u) async {
    await showSheet<void>(context, builder: (_) => _UserSheet(u));
    _load();
  }

  Future<void> _create() async {
    final made = await showSheet<bool>(context, builder: (_) => const _CreateSheet());
    if (made != true || !mounted) return;
    Toast.good(context, 'User created');
    _load(page: 1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, picking = _picked.isNotEmpty;
    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
              child: _Search(
                hint: 'Search by name or email',
                onChanged: (s) {
                  _find = s;
                  _load(page: 1);
                },
              ),
            ),
            Expanded(
              child: _Page(
                loading: _loading,
                error: _error,
                onRefresh: _load,
                slivers: [
                  if (_users.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Blank(
                          icon: Ic.users,
                          title: 'Nobody found',
                          text: _find.isEmpty ? 'New users will show up here.' : 'Nobody matches “$_find”.',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 90),
                      sliver: SliverList.list(
                        children: [
                          RList(
                            children: [
                              for (final u in _users)
                                _UserRow(
                                  u,
                                  picking: picking,
                                  picked: _picked.contains(u['_id']),
                                  onTap: () => picking ? _pick(u['_id'].toString()) : _open(u),
                                  onHold: () => _pick(u['_id'].toString()),
                                ),
                            ],
                          ),
                          if (!picking)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
                              child: Text('Hold a name to choose several.', style: T.small.copyWith(color: c.sub)),
                            ),
                          _Pages(
                            page: _page,
                            pages: _pages,
                            onGo: (p) => _load(page: p),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        Positioned(
          right: kGutter,
          left: picking ? kGutter : null,
          bottom: MediaQuery.paddingOf(context).bottom + 12,
          child: picking
              ? Row(
                  children: [
                    Expanded(
                      child: RButton('Delete ${_picked.length}', look: Look.danger, onTap: _deletePicked),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: RButton('Cancel', onTap: () => setState(_picked.clear))),
                  ],
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Corner.control),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 6))],
                  ),
                  child: RButton(
                    'Create user',
                    icon: Ic.uplus,
                    height: 54,
                    round: true,
                    fontSize: 16,
                    expand: false,
                    onTap: _create,
                  ),
                ),
        ),
      ],
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow(this.u, {required this.picking, required this.picked, required this.onTap, required this.onHold});
  final Map<String, dynamic> u;
  final bool picking, picked;
  final VoidCallback onTap, onHold;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      onLongPress: onHold,
      selected: picking ? picked : null,
      scale: .99,
      child: PersonRow(
        name: '${u['name'] ?? 'Unknown'}',
        verified: u['verificationStatus'] == 'verified',
        detail: '${u['email'] ?? ''}',
        trailing: picking
            ? AnimatedContainer(
                duration: Motion.press,
                width: 27,
                height: 27,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: picked ? c.accent : c.bg,
                  border: Border.all(color: picked ? c.accent : c.lineStrong, width: 2),
                ),
                child: picked ? RIcon(Ic.check, size: 15, color: c.onAccent, weight: 3) : null,
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_date(u['createdAt']), style: T.small.copyWith(color: c.sub)),
                  const SizedBox(width: 9),
                  RIcon(Ic.right, size: 17, color: c.sub, weight: 2.2),
                ],
              ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.icon, this.label, this.value);
  final Ic icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Row(
      children: [
        RIcon(icon, size: 20, color: context.c.sub),
        const SizedBox(width: 14),
        Text(label, style: T.body.copyWith(color: context.c.ink)),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: T.of(16, 650, color: context.c.ink, height: 1.25),
          ),
        ),
      ],
    ),
  );
}

class _UserSheet extends StatefulWidget {
  const _UserSheet(this.user);
  final Map<String, dynamic> user;
  @override
  State<_UserSheet> createState() => _UserSheetState();
}

class _UserSheetState extends State<_UserSheet> {
  late Map<String, dynamic> _u = widget.user;
  late final _name = TextEditingController(text: '${_u['name'] ?? ''}'),
      _age = TextEditingController(text: '${_u['age'] ?? ''}');
  bool _editing = false, _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _do(Future<void> Function() work, String done, {bool close = true}) async {
    setState(() => _busy = true);
    try {
      await work();
      if (!mounted) return;
      Toast.good(context, done);
      if (close) Navigator.pop(context);
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _do(
    () async {
      final r = await AdminService.updateUser(_u['_id'], name: _name.text.trim(), age: _age.text.trim());
      if (!mounted) return;
      setState(() {
        _u = Map<String, dynamic>.from(r['user'] as Map? ?? _u);
        _editing = false;
      });
    },
    'Saved',
    close: false,
  );

  Future<void> _revoke() async {
    if (await confirm(
      context,
      title: 'Take away the tick?',
      text: '${_u['name']} is no longer shown as verified and can send an ID again.',
      yes: 'Take it away',
      danger: true,
    )) {
      _do(() => AdminService.rejectVerification(_u['_id']), 'No longer verified');
    }
  }

  Future<void> _delete() async {
    if (await confirm(
      context,
      title: 'Delete ${_u['name']}?',
      text: 'The account ${_u['email']} and its rides are deleted for good. This can’t be undone.',
      yes: 'Delete user',
      danger: true,
    )) {
      _do(() => AdminService.deleteUser(_u['_id']), 'User deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = '${_u['verificationStatus'] ?? 'none'}', id = '${_u['_id'] ?? ''}';
    return AnimatedSize(
      duration: Motion.base,
      curve: Motion.out,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PersonRow(
            name: '${_u['name'] ?? 'Unknown'}',
            verified: status == 'verified',
            detail: '${_u['email'] ?? ''}',
            avatar: 60,
            height: 76,
            trailing: RoundButton(
              _editing ? Ic.close : Ic.edit,
              label: _editing ? 'Stop editing' : 'Edit',
              onTap: () => setState(() => _editing = !_editing),
            ),
          ),
          const SizedBox(height: 10),
          if (_editing) ...[
            RField(label: 'Name', icon: Ic.user, controller: _name, capitals: TextCapitalization.words),
            const SizedBox(height: 10),
            RField(
              label: 'Age',
              icon: Ic.cake,
              controller: _age,
              maxLength: 3,
              keyboard: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            const SizedBox(height: 16),
            RButton('Save', busy: _busy, onTap: _save),
          ] else ...[
            _Detail(Ic.cake, 'Age', '${_u['age'] ?? ''}'.isEmpty ? 'Not set' : '${_u['age']}'),
            const Line(),
            _Detail(Ic.cal, 'Joined', _dateAndYear(_u['createdAt'])),
            const Line(),
            Pressable(
              onTap: () {
                Clipboard.setData(ClipboardData(text: id));
                Toast.say(context, 'User ID copied');
              },
              label: 'User ID, copy',
              scale: .99,
              child: _Detail(
                Ic.key,
                'User ID',
                id.length > 12 ? '${id.substring(0, 6)}…${id.substring(id.length - 4)}' : id,
              ),
            ),
            const Line(),
            _Detail(Ic.shield, 'Account', switch (status) {
              'verified' => 'Verified',
              'pending' => 'Waiting for approval',
              _ => 'Not verified',
            }),
            const SizedBox(height: 16),
            if ('${_u['idUrl'] ?? ''}'.isNotEmpty) ...[
              RButton('View ID document', icon: Ic.image, look: Look.quiet, onTap: () => _openId(context, _u['idUrl'])),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                if (status == 'verified') ...[
                  Expanded(
                    child: RButton('Revoke tick', look: Look.outline, onTap: _busy ? null : _revoke),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: RButton('Delete user', look: Look.danger, busy: _busy, onTap: _delete),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CreateSheet extends StatefulWidget {
  const _CreateSheet();
  @override
  State<_CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends State<_CreateSheet> {
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController(),
      _age = TextEditingController();
  final _emailAt = FocusNode(), _passwordAt = FocusNode(), _ageAt = FocusNode();
  bool _busy = false;

  @override
  void dispose() {
    for (final d in <ChangeNotifier>[_name, _email, _password, _age, _emailAt, _passwordAt, _ageAt]) {
      d.dispose();
    }
    super.dispose();
  }

  Future<void> _create() async {
    if (_name.text.trim().isEmpty || _email.text.trim().isEmpty) return Toast.bad(context, 'Add a name and an email.');
    if (_password.text.length < 8) return Toast.bad(context, 'Use a password of at least 8 characters.');
    setState(() => _busy = true);
    try {
      await AdminService.createUser(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        age: _age.text.trim().isEmpty ? null : _age.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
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
      Text('Create user', style: T.heading.copyWith(color: context.c.ink)),
      const SizedBox(height: 4),
      Text('They can log in right away. No email code needed.', style: T.note.copyWith(color: context.c.sub)),
      const SizedBox(height: 16),
      RField(label: 'Full name', icon: Ic.user, controller: _name, next: _emailAt, capitals: TextCapitalization.words),
      const SizedBox(height: 10),
      RField(
        label: 'Email',
        icon: Ic.mail,
        controller: _email,
        focus: _emailAt,
        next: _passwordAt,
        keyboard: TextInputType.emailAddress,
      ),
      const SizedBox(height: 10),
      RField(
        label: 'Password',
        icon: Ic.lock,
        controller: _password,
        focus: _passwordAt,
        next: _ageAt,
        hidden: true,
        hint: 'At least 8 characters',
      ),
      const SizedBox(height: 10),
      RField(
        label: 'Age, if you know it',
        icon: Ic.cake,
        controller: _age,
        focus: _ageAt,
        maxLength: 3,
        keyboard: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      const SizedBox(height: 16),
      RButton('Create user', busy: _busy, onTap: _create),
    ],
  );
}

// ── Rides ───────────────────────────────────────────────────────────────────

(String, Tone) _statusOf(String s) => switch (s) {
  'started' => ('Started', Tone.plain),
  'completed' => ('Completed', Tone.good),
  'cancelled' => ('Cancelled', Tone.bad),
  '' => ('Unknown', Tone.plain),
  _ => (s[0].toUpperCase() + s.substring(1), Tone.plain),
};

class _Rides extends StatefulWidget {
  const _Rides();
  @override
  State<_Rides> createState() => _RidesState();
}

class _RidesState extends State<_Rides> {
  List<Map<String, dynamic>> _rides = [];
  bool _loading = true;
  String? _error;
  String _find = '', _status = '';
  int _page = 1, _pages = 1, _turn = 0;

  @override
  void initState() {
    super.initState();
    SocketService().on('all_rides_wiped', _wiped);
    _load();
  }

  @override
  void dispose() {
    SocketService().off('all_rides_wiped', _wiped);
    super.dispose();
  }

  void _wiped(dynamic _) => _load(page: 1);

  Future<void> _load({int? page}) async {
    final turn = ++_turn;
    try {
      final d = await AdminService.getAllRides(status: _status, driverEmail: _find, page: page ?? _page);
      if (!mounted || turn != _turn) return;
      setState(() {
        _rides = [for (final r in d['rides'] as List? ?? const []) SocketService.deepConvertMap(r)];
        _page = d['pagination']?['page'] ?? 1;
        _pages = d['pagination']?['pages'] ?? 1;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted && turn == _turn) setState(() => _error = 'Check your internet and try again.');
    }
  }

  Future<void> _open(RideView r) async {
    await showSheet<void>(context, builder: (_) => _RideSheet(r));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
          child: _Search(
            hint: 'Search by driver email',
            onChanged: (s) {
              _find = s;
              _load(page: 1);
            },
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: kGutter),
            children: [
              Chips<String>(
                options: const {
                  '': 'All',
                  'available': 'Available',
                  'accepted': 'Accepted',
                  'started': 'Started',
                  'completed': 'Completed',
                  'cancelled': 'Cancelled',
                },
                value: _status,
                onChanged: (s) {
                  setState(() => _status = s);
                  _load(page: 1);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _Page(
            loading: _loading,
            error: _error,
            onRefresh: _load,
            what: 'rides',
            slivers: [
              if (_rides.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Blank(icon: Ic.car, title: 'No rides here', text: 'Try another filter or email.'),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: kGutter),
                  sliver: SliverList.list(
                    children: [
                      for (final r in _rides.map(RideView.new))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: RCard(
                            onTap: () => _open(r),
                            padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 86,
                                  height: 66,
                                  child: Image.asset(
                                    'assets/cars/${r.vehicle == 'Bike'
                                        ? 'bike'
                                        : r.vehicle == 'SUV'
                                        ? 'suv'
                                        : 'sedan'}.webp',
                                    fit: BoxFit.contain,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      FromTo(
                                        placeName(r.raw['pickupLocation']?.toString() ?? ''),
                                        placeName(r.raw['destination']?.toString() ?? ''),
                                        size: 16,
                                      ),
                                      Text(
                                        r.driverEmail,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: T.small.copyWith(color: c.sub),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Pill(_statusOf(r.status).$1, tone: _statusOf(r.status).$2),
                                          const SizedBox(width: 9),
                                          Text(rupees(r.fare), style: T.of(15, 700, color: c.ink, figures: true)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                RIcon(Ic.right, size: 17, color: c.sub, weight: 2.2),
                              ],
                            ),
                          ),
                        ),
                      _Pages(
                        page: _page,
                        pages: _pages,
                        onGo: (p) => _load(page: p),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RideSheet extends StatefulWidget {
  const _RideSheet(this.ride);
  final RideView ride;
  @override
  State<_RideSheet> createState() => _RideSheetState();
}

class _RideSheetState extends State<_RideSheet> {
  bool _busy = false;

  Future<void> _do(Future<void> Function() work, String done) async {
    setState(() => _busy = true);
    try {
      await work();
      if (!mounted) return;
      Toast.good(context, done);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      Toast.bad(context, e.toString());
    }
  }

  Future<void> _cancel() async {
    if (await confirm(
      context,
      title: 'Cancel this ride?',
      text: 'Everyone on it is told, and people still waiting for an answer are declined.',
      yes: 'Cancel ride',
      danger: true,
    )) {
      _do(() => AdminService.forceCancelRide(widget.ride.id), 'Ride cancelled');
    }
  }

  Future<void> _delete() async {
    if (await confirm(
      context,
      title: 'Delete this ride?',
      text: 'It disappears from everyone’s history too. This can’t be undone.',
      yes: 'Delete ride',
      danger: true,
    )) {
      _do(() => AdminService.deleteRide(widget.ride.id), 'Ride deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = widget.ride, d = r.raw, leaves = r.leaves;
    final (status, tone) = _statusOf(r.status);
    final kicked = {for (final e in d['kicked'] as List? ?? const []) e.toString().toLowerCase()};
    String when(String email) => _moment(r.detailsOf(email)?[kicked.contains(email) ? 'kickedAt' : 'droppedAt']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Ride', style: T.heading.copyWith(color: c.ink)),
            ),
            Pill(status, tone: tone),
          ],
        ),
        const SizedBox(height: 14),
        RCard(
          child: TripLine(
            from: placeName('${d['pickupLocation'] ?? ''}'),
            fromNote: placeDetail('${d['pickupLocation'] ?? ''}'),
            to: placeName('${d['destination'] ?? ''}'),
            toNote: placeDetail('${d['destination'] ?? ''}'),
          ),
        ),
        const SizedBox(height: 6),
        PersonRow(name: r.driverName, verified: r.driverVerified, detail: r.driverEmail),
        const Line(),
        _Detail(
          Ic.clock,
          'Leaves',
          leaves == null ? '${d['departureTime'] ?? 'Not set'}' : '${dayLabel(leaves)} at ${clockLabel(leaves)}',
        ),
        const Line(),
        _Detail(Ic.car, 'Vehicle', '${r.vehicle}, ${RouteKind.of(r.route).title.toLowerCase()}'),
        const Line(),
        _Detail(Ic.seat, 'Seats left', '${d['availableSeats'] ?? r.freeSeats} of ${r.totalSeats}'),
        const Line(),
        _Detail(Ic.wallet, 'Per seat', rupees(r.fare)),
        if (r.riders.isNotEmpty || kicked.isNotEmpty) ...[
          const SizedBox(height: 14),
          const SectionTitle('Riders'),
          const SizedBox(height: 4),
          for (final p in [
            ...r.riders,
            for (final e in kicked)
              if (!r.riders.any((x) => x.email == e)) r.rider(e),
          ])
            PersonRow(
              name: p.name,
              verified: p.verified,
              height: 78,
              detail:
                  '${p.email}\n${kicked.contains(p.email)
                      ? 'Removed'
                      : p.dropped
                      ? 'Dropped'
                      : p.boarded
                      ? 'In the car'
                      : 'Has a seat'}${when(p.email).isEmpty ? '' : ' ${when(p.email).toLowerCase()}'}',
              trailing: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(rupees(p.fare), style: T.figure(19, color: c.ink)),
                  const SizedBox(height: 4),
                  Text(p.paid ? 'Paid' : 'Not paid', style: T.of(13, 650, color: p.paid ? c.go : c.sub)),
                ],
              ),
            ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            if (!r.finished && !r.cancelled) ...[
              Expanded(
                child: RButton('Cancel ride', look: Look.outline, onTap: _busy ? null : _cancel),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: RButton('Delete ride', look: Look.danger, busy: _busy, onTap: _delete),
            ),
          ],
        ),
      ],
    );
  }
}

// ── IDs to check ────────────────────────────────────────────────────────────

class _Checks extends StatefulWidget {
  const _Checks();
  @override
  State<_Checks> createState() => _ChecksState();
}

class _ChecksState extends State<_Checks> {
  List<Map<String, dynamic>>? _waiting;
  String? _error;
  final _busy = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final all = await AdminService.getPendingVerifications();
      if (!mounted) return;
      setState(() {
        _waiting = [for (final u in all) Map<String, dynamic>.from(u as Map)];
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _waiting == null ? 'Check your internet and try again.' : null);
    }
  }

  Future<void> _answer(Map<String, dynamic> u, bool yes) async {
    final id = '${u['_id']}';
    if (!yes &&
        !await confirm(
          context,
          title: 'Reject this ID?',
          text: '${u['name']} doesn’t get a tick and can send another photo.',
          yes: 'Reject',
          danger: true,
        )) {
      return;
    }
    if (!mounted || !_busy.add(id)) return;
    setState(() {});
    try {
      yes ? await AdminService.approveVerification(id) : await AdminService.rejectVerification(id);
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Toast.good(context, yes ? '${u['name']} is verified' : 'Rejected');
      setState(() => _waiting!.removeWhere((x) => x['_id'] == u['_id']));
      _load();
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  /// Whose ID is open. The first in line until somebody picks another.
  String? _open;

  Widget _answers(BuildContext context, Map<String, dynamic> u) {
    final c = context.c, busy = _busy.contains('${u['_id']}');
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Column(
        children: [
          Pressable(
            onTap: () => _openId(context, u['idUrl']),
            radius: Corner.control,
            scale: .985,
            label: 'ID document, view full size',
            child: Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(Corner.control)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RIcon(Ic.image, size: 28, color: c.sub),
                  const SizedBox(height: 10),
                  Text('ID document', style: T.strong.copyWith(color: c.ink)),
                  const SizedBox(height: 2),
                  Text('Tap to view full size', style: T.note.copyWith(color: c.sub)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: RButton(
                  'Reject',
                  look: Look.outline,
                  ink: c.bad,
                  height: 54,
                  onTap: busy ? null : () => _answer(u, false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: RButton(
                  'Approve',
                  icon: Ic.check,
                  look: Look.good,
                  height: 54,
                  busy: busy,
                  onTap: () => _answer(u, true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _waiting ?? const [];
    final open = all.any((u) => u['_id'] == _open) ? _open : all.firstOrNull?['_id'];
    return _Page(
      loading: _waiting == null,
      error: _error,
      onRefresh: _load,
      slivers: [
        if (all.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Blank(
                icon: Ic.shield,
                title: 'All checked',
                text: 'When someone sends an ID, it shows up here for you to approve.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: kGutter),
            sliver: SliverList.list(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 2, 2, 12),
                  child: SectionTitle(all.length == 1 ? '1 person waiting' : '${all.length} people waiting'),
                ),
                SoftList(
                  children: [
                    for (final u in all)
                      Padding(
                        key: ValueKey(u['_id']),
                        padding: const EdgeInsets.only(bottom: 12),
                        child: RCard(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                          child: Column(
                            children: [
                              PersonRow(
                                name: '${u['name'] ?? 'Unknown'}',
                                detail: '${u['email'] ?? ''}',
                                onTap: u['_id'] == open ? null : () => setState(() => _open = u['_id'].toString()),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Pill('Waiting'),
                                    if (u['_id'] != open) ...[
                                      const SizedBox(width: 10),
                                      RIcon(Ic.down, size: 18, color: context.c.sub, weight: 2.2),
                                    ],
                                  ],
                                ),
                              ),
                              AnimatedSize(
                                duration: Motion.base,
                                curve: Motion.out,
                                alignment: Alignment.topCenter,
                                child: u['_id'] == open ? _answers(context, u) : const SizedBox(width: double.infinity),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A big number with what it counts under it.
class _Count extends StatelessWidget {
  const _Count(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: T.figure(34, color: context.c.ink)),
      ),
      const SizedBox(height: 2),
      Text(label, style: T.small.copyWith(color: context.c.sub)),
    ],
  );
}
