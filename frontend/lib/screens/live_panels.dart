import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/ride_view.dart';
import '../core/trip_plan.dart';
import '../services/weather_service.dart';
import '../ui/controls.dart';
import '../ui/film.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/refresh.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';

String firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

/// The white panel over the map. Its content changes in place: the old step
/// clears first, then the next one arrives while the panel grows or shrinks.
class _Panel extends StatelessWidget {
  const _Panel({required this.id, required this.child, this.onUp});
  final String id;
  final Widget child;

  /// Pulled up or tapped on the handle.
  final VoidCallback? onUp;

  @override
  Widget build(BuildContext context) {
    final c = context.c, bottom = MediaQuery.paddingOf(context).bottom;
    return GestureDetector(
      onVerticalDragEnd: onUp == null ? null : (d) => (d.primaryVelocity ?? 0) < -250 ? onUp!() : null,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Corner.sheet)),
          boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 24, offset: Offset(0, -4))],
        ),
        padding: EdgeInsets.fromLTRB(20, onUp == null ? 26 : 0, 20, (bottom > 16 ? bottom : 16) + 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onUp != null)
              Semantics(
                button: true,
                label: 'Show the whole trip',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onUp,
                  child: SizedBox(
                    height: 28,
                    width: 120,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(3)),
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedSize(
              duration: Motion.calm(context) ? const Duration(milliseconds: 1) : const Duration(milliseconds: 380),
              curve: Motion.sheet,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: const Interval(.3, 1, curve: Motion.out),
                switchOutCurve: const Interval(.65, 1),
                layoutBuilder: (now, before) => Stack(
                  children: [
                    for (final b in before) Positioned(left: 0, right: 0, top: 0, child: IgnorePointer(child: b)),
                    ?now,
                  ],
                ),
                child: KeyedSubtree(key: ValueKey(id), child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The card at the top of the live map: where to go next, and why.
class NextBar extends StatelessWidget {
  const NextBar({
    super.key,
    required this.title,
    required this.sub,
    this.above,
    this.dark = false,
    this.waiting = false,
    this.onDirections,
  });
  final String title, sub;
  final String? above;

  /// Black when somebody has to act now.
  final bool dark, waiting;
  final VoidCallback? onDirections;

  @override
  Widget build(BuildContext context) {
    final c = context.c, ink = dark ? c.onAccent : c.ink;
    return AnimatedContainer(
      duration: Motion.base,
      curve: Motion.out,
      padding: const EdgeInsets.fromLTRB(4, 11, 13, 12),
      decoration: BoxDecoration(
        color: dark ? c.accent : c.bg,
        borderRadius: BorderRadius.circular(Corner.card),
        boxShadow: const [BoxShadow(color: Color(0x24000000), blurRadius: 18, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Pressable(
            onTap: () => Navigator.maybePop(context),
            label: 'Back',
            radius: 24,
            scale: .9,
            child: SizedBox.square(
              dimension: 50,
              child: Center(child: RIcon(Ic.back, size: 22, color: ink, weight: 2.1)),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Swap(
                alignment: Alignment.centerLeft,
                child: Column(
                  key: ValueKey('$above$title$sub'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (above != null) Text(above!, style: T.note.copyWith(color: c.sub, height: 1.2)),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.of(24, 750, color: ink, height: 1.2, track: -.025),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: T.of(15.5, 550, color: ink, height: 1.25),
                          ),
                        ),
                        if (waiting) ...[const SizedBox(width: 8), const Dots(size: 5)],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onDirections != null) ...[
            const SizedBox(width: 10),
            RoundButton(
              Ic.nav,
              label: 'Directions',
              size: 52,
              iconSize: 23,
              fill: c.accent,
              ink: c.onAccent,
              onTap: onDirections!,
            ),
          ],
        ],
      ),
    );
  }
}

/// The driver's trip: who is in, who gets in and out where, and a button on
/// the stop that needs one.
class DriverPanel extends StatefulWidget {
  const DriverPanel({
    super.key,
    required this.ride,
    required this.plan,
    required this.busy,
    required this.onArrive,
    required this.onBoard,
    required this.onDrop,
    required this.onEnd,
    required this.onRiders,
    required this.onChat,
  });
  final RideView ride;
  final TripPlan plan;
  final bool busy;
  final ValueChanged<Rider> onArrive, onBoard, onDrop;
  final VoidCallback onEnd, onRiders;
  final VoidCallback? onChat;

  @override
  State<DriverPanel> createState() => _DriverPanelState();
}

class _DriverPanelState extends State<DriverPanel> {
  final _scroll = ScrollController();
  String? _shown;

  static String _id(TripStop s) => '${s.kind.name}${s.who.email}';

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(DriverPanel old) {
    super.didUpdateWidget(old);
    _follow();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// A long trip scrolls by itself, so the stop that counts is in view.
  void _follow() {
    final now = widget.plan.current;
    if (now == null || _id(now) == _shown) return;
    final first = _shown == null;
    _shown = _id(now);
    // The stop before it stays in view as well, whole
    final at = math.max(0, widget.plan.stops.indexOf(now) - 1) * _StopRow.height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final to = math.min(at, _scroll.position.maxScrollExtent);
      if (first || Motion.calm(context)) return _scroll.jumpTo(to);
      _scroll.animateTo(to, duration: Motion.slow, curve: Motion.out);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = widget.ride, p = widget.plan;
    final taken = r.riders.where((x) => x.boarded && !x.dropped).fold(0, (n, x) => n + x.seats);
    final over = p.step == DriverStep.finish || p.step == DriverStep.driveToEnd;
    final nonstop = r.route == 'nonstop';

    // The next thing to do has the big button; the list only offers what else
    // is possible, such as letting someone out early
    Widget? action(TripStop s) =>
        !s.done && s != p.current && s.kind == StopKind.drop && s.who.boarded && !nonstop
        ? RButton(
            'Drop off',
            height: 44,
            fontSize: 15.5,
            expand: false,
            look: Look.quiet,
            onTap: () => widget.onDrop(s.who),
          )
        : null;

    final who = p.current?.who, name = who == null ? '' : firstName(who.name);
    final (String main, VoidCallback onMain) = switch (p.step) {
      DriverStep.goToPickup => ('I’ve arrived', () => widget.onArrive(who!)),
      DriverStep.waitForRider => ('$name is in', () => widget.onBoard(who!)),
      DriverStep.dropRider => ('Drop off $name', () => widget.onDrop(who!)),
      DriverStep.driveToEnd => ('We’re there', widget.onEnd),
      DriverStep.finish => ('Finish ride', widget.onEnd),
    };

    // Four stops fit; more of them scroll
    final room = MediaQuery.sizeOf(context).height * .26, long = p.stops.length * _StopRow.height > room + 8;
    return _Panel(
      id: 'trip',
      onUp: widget.onRiders,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'To ${placeName((r.raw['destination'] ?? '').toString())}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.of(21, 750, color: c.ink, height: 1.25, track: -.015),
                    ),
                    const SizedBox(height: 7),
                    SeatsLine(filled: taken, total: r.totalSeats, text: '$taken of ${r.totalSeats} seats taken'),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (!over)
                RButton(
                'End',
                height: 47,
                fontSize: 16,
                expand: false,
                look: Look.outline,
                onTap: widget.onEnd,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: room),
            child: ShaderMask(
              // A list that goes on fades out at its lower edge
              shaderCallback: (b) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, long ? .86 : 1, 1],
                colors: [Colors.white, Colors.white, long ? const Color(0x00FFFFFF) : Colors.white],
              ).createShader(b),
              blendMode: BlendMode.dstIn,
              child: SingleChildScrollView(
                controller: _scroll,
                child: Column(
                  children: [
                    for (final (i, s) in p.stops.indexed)
                      _StopRow(
                        s,
                        key: ValueKey(_id(s)),
                        now: s == p.current,
                        last: i == p.stops.length - 1,
                        action: action(s),
                      ),
                    if (p.stops.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text('Nobody is riding along any more.', style: T.body.copyWith(color: c.sub)),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          RButton(main, height: 64, fontSize: 20, busy: widget.busy, onTap: onMain),
          const SizedBox(height: 10),
          Row(
            children: [
              if (widget.onChat != null) ...[
                Expanded(
                  child: RButton(
                    'Chat',
                    icon: Ic.chat,
                    look: Look.quiet,
                    height: 50,
                    fontSize: 16,
                    onTap: widget.onChat,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: RButton(
                  'Riders',
                  icon: Ic.users,
                  look: Look.quiet,
                  height: 50,
                  fontSize: 16,
                  onTap: widget.onRiders,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The seat signs with the same said in words.
class SeatsLine extends StatelessWidget {
  const SeatsLine({super.key, required this.filled, required this.total, required this.text});
  final int filled, total;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(
        child: Seats(filled: filled, total: total, size: 14),
      ),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: T.note.copyWith(color: context.c.sub),
        ),
      ),
    ],
  );
}

/// What a rider needs to know now.
class RiderPanel extends StatelessWidget {
  const RiderPanel({
    super.key,
    required this.ride,
    required this.mine,
    required this.busy,
    required this.onBoard,
    this.note,
    this.onChat,
  });
  final RideView ride;
  final Rider mine;
  final bool busy;
  final String? note;
  final VoidCallback? onChat;
  final VoidCallback onBoard;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final chat = onChat == null ? null : RoundButton(Ic.chat, label: 'Chat', size: 50, onTap: onChat!);
    return _Panel(
      id: '${mine.arrived}${mine.boarded}',
      child: mine.boarded
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Your drop', style: T.note.copyWith(color: c.sub)),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            placeName(mine.to),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: T.of(30, 750, color: c.ink, height: 1.12, track: -.03),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              placeDetail(mine.to).split(', ').first,
                              if (mine.distance > 0) '${mine.distance.toStringAsFixed(1)} km from pickup',
                            ].where((s) => s.isNotEmpty).join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: T.of(16, 450, color: c.sub),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(rupees(mine.fare), style: T.figure(28, color: c.ink)),
                  ],
                ),
                const SizedBox(height: 14),
                const Line(),
                PersonRow(
                  name: ride.driverName,
                  verified: ride.driverVerified,
                  detail: '${ride.vehicle}, your driver',
                  height: 78,
                  trailing: chat,
                ),
                const Line(),
                if (ride.raw['destLat'] is num && ride.raw['destLng'] is num)
                  WeatherNote(
                    lat: (ride.raw['destLat'] as num).toDouble(),
                    lng: (ride.raw['destLng'] as num).toDouble(),
                    look: WeatherLook.row,
                  ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/cars/${ride.vehicle == 'Bike' ? 'bike' : (ride.vehicle == 'SUV' ? 'suv' : 'sedan')}.webp',
                      width: 148,
                      height: 94,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NameTag(ride.driverName, verified: ride.driverVerified, size: 19),
                          const SizedBox(height: 2),
                          Text('${ride.vehicle}, your driver', style: T.note.copyWith(color: c.sub)),
                        ],
                      ),
                    ),
                    if (chat != null) ...[const SizedBox(width: 10), chat],
                  ],
                ),
                const SizedBox(height: 14),
                TripLine(
                  from: placeName(mine.from),
                  fromNote: 'Your pickup',
                  to: placeName(mine.to),
                  toNote: 'Your drop',
                ),
                const SizedBox(height: 16),
                if (mine.arrived)
                  RButton('I’m in the car', height: 64, fontSize: 20, busy: busy, onTap: onBoard)
                else if (note != null) ...[
                  const Line(),
                  Padding(padding: const EdgeInsets.fromLTRB(2, 14, 4, 4), child: Private(note!)),
                ],
              ],
            ),
    );
  }
}

/// "You're in", on the map while riding along.
class InPill extends StatelessWidget {
  const InPill({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    padding: const EdgeInsets.symmetric(horizontal: 17),
    decoration: BoxDecoration(
      color: context.c.bg,
      borderRadius: BorderRadius.circular(23),
      boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 12, offset: Offset(0, 3))],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: context.c.go),
        ),
        const SizedBox(width: 9),
        Text('You’re in', style: T.of(17, 700, color: context.c.ink, height: 1.2)),
      ],
    ),
  );
}

/// A quiet line about who can see what, or how to stay safe.
class Private extends StatelessWidget {
  const Private(this.text, {super.key, this.icon = Ic.lock});
  final String text;
  final Ic icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      RIcon(icon, size: 17, color: context.c.sub),
      const SizedBox(width: 11),
      Expanded(
        child: Text(text, style: T.note.copyWith(color: context.c.sub)),
      ),
    ],
  );
}

/// Before the driver starts: who, where and when, and nothing else.
class RideLobby extends StatelessWidget {
  const RideLobby({
    super.key,
    required this.ride,
    required this.me,
    required this.driving,
    required this.starting,
    required this.onRefresh,
    required this.onStart,
    required this.onRider,
    required this.onChat,
    this.onMore,
  });
  final RideView ride;
  final String me;
  final bool driving, starting;
  final Future<void> Function() onRefresh;
  final VoidCallback onStart;
  final ValueChanged<Rider> onRider;
  final VoidCallback? onChat, onMore;

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = ride, top = MediaQuery.paddingOf(context).top, leaves = r.leaves;
    final day = leaves == null ? '' : dayLabel(leaves),
        when = leaves == null ? '' : '${day.startsWith('To') ? day.toLowerCase() : day} at ${clockLabel(leaves)}';
    final mine = r.rider(me), driver = firstName(r.driverName);
    final others = driving ? 0 : r.riders.where((p) => p.email != mine.email).length;
    final width = MediaQuery.sizeOf(context).width, film = width / (1320 / 1130);
    final from = r.raw['pickupLat'], lng = r.raw['pickupLng'];

    return Column(
      children: [
        Expanded(
          child: RefreshPage(
            onRefresh: onRefresh,
            what: 'changes',
            top: top,
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    SizedBox(
                      width: width,
                      height: film,
                      child: const LoopFilm('road', ratio: 1320 / 1130, label: 'Cars on a snowy mountain road'),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: top + 40,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [.3, 1],
                            colors: [Color(0xE6FFFFFF), Color(0x00FFFFFF)],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: -1,
                      height: film * .5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0, .8],
                            colors: [c.bg.withValues(alpha: 0), c.bg],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: kGutter,
                      top: top + 8,
                      child: RoundButton(
                        Ic.back,
                        label: 'Back',
                        floating: true,
                        onTap: () => Navigator.maybePop(context),
                      ),
                    ),
                    if (onMore != null)
                      Positioned(
                        right: kGutter,
                        top: top + 8,
                        child: RoundButton(
                          Ic.more,
                          label: 'More, including cancel ride',
                          floating: true,
                          onTap: onMore!,
                        ),
                      ),
                    if (!driving && onChat != null)
                      Positioned(
                        right: kGutter,
                        top: top + 8,
                        child: RoundButton(Ic.chat, label: 'Chat with $driver', floating: true, onTap: onChat!),
                      ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Semantics(
                                  header: true,
                                  child: Text(
                                    driving ? 'Ready to go' : 'You’re all set',
                                    style: T.title.copyWith(color: c.ink),
                                  ),
                                ),
                              ),
                              if (from is num && lng is num) WeatherNote(lat: from.toDouble(), lng: lng.toDouble()),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            driving ? '${placeName(r.toFor(me))}, $when' : '$driver picks you up $when',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: T.of(17, 450, color: c.sub),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(kGutter, 20, kGutter, 16),
                sliver: SliverList.list(
                  children: [
                    if (driving)
                      RList(
                        children: [
                          SizedBox(
                            height: 50,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text('Passengers', style: T.strong.copyWith(color: c.ink)),
                                ),
                                SeatsLine(
                                  filled: r.takenSeats,
                                  total: r.totalSeats,
                                  text: '${r.takenSeats} of ${r.totalSeats}',
                                ),
                              ],
                            ),
                          ),
                          for (final p in r.riders)
                            PersonRow(
                              name: p.name,
                              verified: p.verified,
                              detail: '${p.seats > 1 ? '${p.seats} seats, gets' : 'Gets'} in at ${placeName(p.from)}',
                              trailing: RIcon(Ic.right, size: 18, color: c.sub, weight: 2.2),
                              height: 76,
                              onTap: () => onRider(p),
                            ),
                        ],
                      )
                    else
                      RCard(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
                        child: Column(
                          children: [
                            TripLine(
                              from: placeName(mine.from),
                              fromNote: leaves == null ? null : 'Be here by ${clockLabel(leaves)}',
                              to: placeName(mine.to),
                              toNote: 'Your drop',
                            ),
                            const SizedBox(height: 16),
                            const Line(),
                            PersonRow(
                              name: r.driverName,
                              verified: r.driverVerified,
                              detail:
                                  '${r.vehicle}, ${others == 0 ? 'your driver' : '$others other${others == 1 ? '' : 's'} riding'}',
                              trailing: Text(rupees(mine.fare), style: T.figure(28, color: c.ink)),
                              height: 82,
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
                      child: Private(
                        driving
                            ? 'Riders see your location only after you start.'
                            : 'Your location stays private until $driver starts.',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
                      child: Private(
                        driving
                            ? 'Check each rider’s name before they get in.'
                            : 'Check the name and the ${r.vehicle == 'Bike' ? 'bike' : 'car'} before you get in.',
                        icon: Ic.shield,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Foot(
          child: driving
              ? Row(
                  children: [
                    if (onChat != null) ...[
                      Pressable(
                        onTap: onChat!,
                        label: 'Chat with your riders',
                        child: Container(
                          width: 60,
                          height: 60,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(Corner.control)),
                          child: RIcon(Ic.chat, size: 23, color: c.ink),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: RButton(
                        'Start ride',
                        height: 60,
                        busy: starting,
                        onTap: r.riders.isEmpty ? null : onStart,
                      ),
                    ),
                  ],
                )
              : RButton('Done', onTap: () => Navigator.maybePop(context)),
        ),
      ],
    );
  }
}

/// On its own, in a floating pill, or as a row with all the details.
enum WeatherLook { plain, pill, row }

/// How it is outside, in one small line.
class WeatherNote extends StatefulWidget {
  const WeatherNote({super.key, required this.lat, required this.lng, this.look = WeatherLook.plain});
  final double lat, lng;
  final WeatherLook look;
  @override
  State<WeatherNote> createState() => _WeatherNoteState();
}

class _WeatherNoteState extends State<WeatherNote> {
  static final _known = <String, (DateTime, WeatherNow)>{};
  WeatherNow? _now;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final place = '${widget.lat.toStringAsFixed(1)},${widget.lng.toStringAsFixed(1)}', old = _known[place];
    if (old != null && DateTime.now().difference(old.$1) < const Duration(minutes: 15)) {
      _now = old.$2;
      return;
    }
    final w = await WeatherService.fetch(widget.lat, widget.lng);
    if (w == null) return;
    _known[place] = (DateTime.now(), w);
    if (mounted) setState(() => _now = w);
  }

  @override
  Widget build(BuildContext context) {
    final w = _now, c = context.c;
    if (w == null) return const SizedBox.shrink();
    final icon = switch (w.kind) {
      WeatherKind.clear => w.isDay ? Ic.sun : Ic.moon,
      WeatherKind.partlyCloudy || WeatherKind.cloudy => Ic.cloudsun,
      WeatherKind.fog || WeatherKind.snow => Ic.wind,
      WeatherKind.drizzle || WeatherKind.rain || WeatherKind.thunder => Ic.rain,
    };
    final said = '${w.temperatureC.round()} degrees, ${w.label}';
    if (widget.look == WeatherLook.row) {
      Widget bit(Ic icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RIcon(icon, size: 17, color: c.sub),
          const SizedBox(width: 6),
          Text(text, style: T.of(15, 650, color: c.ink, figures: true)),
        ],
      );
      return Semantics(
        label:
            '$said. Feels like ${w.feelsLikeC.round()}, wind ${w.windKmh.round()} kilometres an hour, humidity ${w.humidity} percent',
        excludeSemantics: true,
        child: SizedBox(
          height: 58,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 350,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      RIcon(icon, size: 26, color: c.ink, weight: 2),
                      const SizedBox(width: 9),
                      Text('${w.temperatureC.round()}°', style: T.figure(25, color: c.ink)),
                    ],
                  ),
                  bit(Ic.temp, 'Feels ${w.feelsLikeC.round()}°'),
                  bit(Ic.wind, '${w.windKmh.round()} km/h'),
                  bit(Ic.drop, '${w.humidity}%'),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final line = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RIcon(icon, size: 21, color: c.ink, weight: 2.1),
        const SizedBox(width: 7),
        Text('${w.temperatureC.round()}°', style: T.of(19, 750, color: c.ink, figures: true)),
      ],
    );
    return Arrive(
      from: 0,
      child: Pressable(
        onTap: () =>
            Toast.say(context, '${w.label}. Feels like ${w.feelsLikeC.round()}°, wind ${w.windKmh.round()} km/h'),
        label: said,
        radius: 23,
        child: widget.look == WeatherLook.plain
            ? line
            : Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: BorderRadius.circular(23),
                  boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 12, offset: Offset(0, 3))],
                ),
                child: line,
              ),
      ),
    );
  }
}

class RideLoading extends StatelessWidget {
  const RideLoading({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      TopBar(title: ''),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(width: 210, height: 34),
            SizedBox(height: 14),
            Bone(width: 260, height: 16),
            SizedBox(height: 28),
            Bone(height: 76, radius: Corner.card),
            SizedBox(height: 12),
            Bone(height: 76, radius: Corner.card),
          ],
        ),
      ),
    ],
  );
}

class RideFailed extends StatelessWidget {
  const RideFailed({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const TopBar(title: ''),
      const Expanded(
        child: Center(
          child: Blank(icon: Ic.cloudoff, title: 'Couldn’t open this ride', text: 'Check your internet and try again.'),
        ),
      ),
      Foot(child: RButton('Try again', onTap: onRetry)),
    ],
  );
}

// ── Sheets ──────────────────────────────────────────────────────────────────

/// One rider gets out: what to collect. True once the driver has it.
Future<bool?> askCollect(BuildContext context, Rider who) => showSheet<bool>(
  context,
  builder: (ctx) {
    final c = ctx.c, name = firstName(who.name);
    return Column(
      children: [
        const SizedBox(height: 10),
        Avatar(who.name, size: 68),
        const SizedBox(height: 16),
        Text('Collect from $name', style: T.body.copyWith(color: c.sub)),
        const SizedBox(height: 8),
        Text(rupees(who.fare), style: T.figure(68, color: c.ink)),
        const SizedBox(height: 28),
        RButton.drive('I’ve got ${rupees(who.fare)}', onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 14),
        RButton('Go back', look: Look.outline, onTap: () => Navigator.pop(ctx, false)),
      ],
    );
  },
);

/// The end of a ride: what everyone pays, and what that comes to. [aboard] are
/// those who get out only now.
Future<bool?> askToEnd(BuildContext context, List<Rider> who, {required bool aboard}) => showSheet<bool>(
  context,
  builder: (ctx) {
    final c = ctx.c, total = who.fold(0, (n, r) => n + r.fare);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        Text(who.isEmpty ? 'End ride' : 'End ride and collect', style: T.heading.copyWith(color: c.ink)),
        const SizedBox(height: 7),
        Text(
          who.isEmpty
              ? 'Nobody rode along. You can finish this ride.'
              : aboard
              ? 'Everyone gets out here. Collect these fares, then finish.'
              : 'Everyone is out of the car. Collect these fares, then finish.',
          style: T.of(16.5, 450, color: c.sub, height: 1.35),
        ),
        const SizedBox(height: 14),
        for (final (i, r) in who.indexed) ...[
          if (i > 0) const Padding(padding: EdgeInsets.only(left: 59), child: Line()),
          PersonRow(
            name: r.name,
            verified: r.verified,
            detail: r.distance > 0
                ? '${r.distance.toStringAsFixed(1)} km'
                : '${r.seats} seat${r.seats == 1 ? '' : 's'}',
            trailing: Text(rupees(r.fare), style: T.figure(25, color: c.ink)),
          ),
        ],
        if (who.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Line(),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 14, 0, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text('Total', style: T.section.copyWith(color: c.ink)),
                ),
                Text(rupees(total), style: T.figure(48, color: c.ink)),
              ],
            ),
          ),
        ],
        RButton('Confirm and finish', height: 60, onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 14),
        RButton('Not yet', look: Look.outline, onTap: () => Navigator.pop(ctx, false)),
      ],
    );
  },
);

/// Everyone on this ride, and a way to take someone off it.
class TripSheet extends StatelessWidget {
  const TripSheet({super.key, required this.ride, required this.onRemove});
  final RideView Function() ride;
  final ValueChanged<Rider> onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = ride();
    final here = r.riders.where((x) => !x.dropped).toList();
    final taken = here.where((x) => x.boarded).fold(0, (n, x) => n + x.seats);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Riders',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: T.heading.copyWith(color: c.ink),
              ),
            ),
            const SizedBox(width: 10),
            RoundButton(Ic.close, label: 'Close', onTap: () => Navigator.pop(context)),
          ],
        ),
        const SizedBox(height: 8),
        SeatsLine(filled: taken, total: r.totalSeats, text: '$taken of ${r.totalSeats} seats taken'),
        const SizedBox(height: 12),
        if (here.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text('Everyone has been dropped off.', style: T.body.copyWith(color: c.sub)),
          ),
        for (final x in here)
          PersonRow(
            name: x.name,
            verified: x.verified,
            detail: '${x.boarded ? 'In the car' : 'Waiting'}, ${rupees(x.fare)}',
            trailing: x.boarded
                ? null
                : RButton(
                    'Remove',
                    look: Look.outline,
                    ink: c.bad,
                    height: 44,
                    fontSize: 15,
                    expand: false,
                    onTap: () => onRemove(x),
                  ),
          ),
      ],
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow(this.stop, {super.key, required this.now, required this.last, this.action});
  final TripStop stop;
  final bool now, last;
  final Widget? action;

  static const height = 55.0;

  @override
  Widget build(BuildContext context) {
    final c = context.c, name = stop.who.name, pick = stop.kind == StopKind.pickup;
    final what = stop.done ? (pick ? '$name is in' : '$name got out') : '$name gets ${pick ? 'in' : 'out'}';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: CustomPaint(
              painter: _StopPainter(done: stop.done, now: now, last: last, ink: c.ink, line: c.lineStrong, sub: c.sub),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: last ? 48 : height),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          what,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: T.of(17, 650, color: stop.done ? c.sub : c.ink, height: 1.25),
                        ),
                        Text(
                          stop.place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: T.note.copyWith(color: c.sub, height: 1.25),
                        ),
                      ],
                    ),
                  ),
                  if (action != null) ...[const SizedBox(width: 10), action!],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StopPainter extends CustomPainter {
  _StopPainter({
    required this.done,
    required this.now,
    required this.last,
    required this.ink,
    required this.line,
    required this.sub,
  });
  final bool done, now, last;
  final Color ink, line, sub;

  @override
  void paint(Canvas canvas, Size size) {
    final o = Offset(size.width / 2, 11);
    if (!last) {
      canvas.drawLine(
        o + const Offset(0, 16),
        Offset(o.dx, size.height - 5),
        Paint()
          ..color = line
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
    final ring = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    if (done) {
      canvas.drawCircle(o, 10, Paint()..color = sub);
      canvas.drawPath(
        Path()
          ..moveTo(o.dx - 4.2, o.dy + .3)
          ..lineTo(o.dx - 1.2, o.dy + 3.2)
          ..lineTo(o.dx + 4.3, o.dy - 3),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else if (now) {
      canvas.drawCircle(o, 10, ring);
      canvas.drawCircle(o, 5, Paint()..color = ink);
    } else if (last) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 14, height: 14), const Radius.circular(4)),
        Paint()..color = ink,
      );
    } else {
      canvas.drawCircle(o, 6, ring);
    }
  }

  @override
  bool shouldRepaint(_StopPainter old) => old.done != done || old.now != now || old.last != last;
}

/// One rider, before setting off.
class RiderSheet extends StatelessWidget {
  const RiderSheet({super.key, required this.who, required this.onRemove});
  final Rider who;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PersonRow(
          name: who.name,
          verified: who.verified,
          avatar: 54,
          detail:
              '${who.seats} seat${who.seats == 1 ? '' : 's'}${who.distance > 0 ? ', ${who.distance.toStringAsFixed(1)} km' : ''}',
          trailing: Text(rupees(who.fare), style: T.figure(30, color: c.ink)),
        ),
        const SizedBox(height: 12),
        RCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: TripLine(
            from: placeName(who.from),
            fromNote: placeDetail(who.from),
            to: placeName(who.to),
            toNote: placeDetail(who.to),
          ),
        ),
        const SizedBox(height: 20),
        RButton('Close', onTap: () => Navigator.pop(context)),
        const SizedBox(height: 10),
        RButton('Remove ${firstName(who.name)}', look: Look.danger, onTap: onRemove),
      ],
    );
  }
}
