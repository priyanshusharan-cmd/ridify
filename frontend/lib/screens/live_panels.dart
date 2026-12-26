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

class PanelTool {
  const PanelTool(this.icon, this.text, this.onTap);
  final Ic icon;
  final String text;
  final VoidCallback onTap;
}

/// The driver's one thing to do now.
class StepPanel extends StatelessWidget {
  const StepPanel({
    super.key,
    required this.id,
    required this.plan,
    required this.title,
    required this.sub,
    required this.main,
    required this.onMain,
    required this.onTrip,
    this.trailing,
    this.tools = const [],
    this.below,
    this.then,
    this.busy = false,
  });
  final String id, title, sub, main;
  final TripPlan plan;
  final Widget? trailing, below;
  final List<PanelTool> tools;
  final VoidCallback onMain, onTrip;
  final String? then;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Panel(
      id: id,
      onUp: onTrip,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TripProgress(
            done: plan.done,
            total: plan.stops.length,
            going: plan.current != null || plan.step == DriverStep.driveToEnd,
          ),
          const SizedBox(height: 18),
          _Head(title: title, sub: sub, trailing: trailing),
          if (below != null) ...[const SizedBox(height: 14), below!],
          if (tools.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (final (i, t) in tools.indexed) ...[
                  if (i > 0) const SizedBox(width: 14),
                  Expanded(
                    child: RButton(t.text, icon: t.icon, look: Look.quiet, height: 54, fontSize: 16, onTap: t.onTap),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 18),
          RButton.drive(main, busy: busy, onTap: onMain),
          if (then != null) ...[
            const SizedBox(height: 14),
            const Line(),
            Pressable(
              onTap: onTrip,
              label: 'Then $then. Show the whole trip',
              scale: .99,
              child: SizedBox(
                height: 50,
                child: Row(
                  children: [
                    Text('Then ', style: T.of(15, 450, color: c.sub)),
                    Expanded(
                      child: Text(
                        then!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.of(15, 700, color: c.ink),
                      ),
                    ),
                    RIcon(Ic.up, size: 18, color: c.sub),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.title, required this.sub, this.trailing});
  final String title, sub;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: T.of(27, 750, color: context.c.ink, height: 1.15, track: -.025),
              ),
              if (sub.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: T.of(16, 450, color: context.c.sub),
                  ),
                ),
            ],
          ),
        ),
      ),
      if (trailing != null) Padding(padding: const EdgeInsets.only(left: 14), child: trailing),
    ],
  );
}

/// One bar per stop: done, being done, still to come.
class TripProgress extends StatelessWidget {
  const TripProgress({super.key, required this.done, required this.total, required this.going});
  final int done, total;
  final bool going;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      label: '$done of $total stops done',
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 5,
                  child: ColoredBox(
                    color: i == done && going ? c.lineStrong : c.line,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: i < done ? 1 : (i == done && going ? .45 : 0)),
                      duration: Motion.slow,
                      curve: Motion.out,
                      builder: (context, v, _) => FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: v,
                        child: ColoredBox(color: c.ink),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What a rider needs to know now.
class RiderPanel extends StatelessWidget {
  const RiderPanel({
    super.key,
    required this.id,
    required this.title,
    required this.sub,
    required this.driver,
    required this.verified,
    required this.vehicle,
    this.fare,
    this.note,
    this.onChat,
    this.main,
    this.busy = false,
    required this.onMain,
  });
  final String id, title, sub, driver, vehicle;
  final bool verified, busy;
  final int? fare;
  final String? note, main;
  final VoidCallback? onChat;
  final VoidCallback onMain;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Panel(
      id: id,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Head(
            title: title,
            sub: sub,
            trailing: fare == null ? null : Text(rupees(fare!), style: T.figure(28, color: c.ink)),
          ),
          const SizedBox(height: 16),
          const Line(),
          PersonRow(
            name: driver,
            verified: verified,
            detail: vehicle,
            height: 82,
            trailing: onChat == null ? null : RoundButton(Ic.chat, label: 'Chat', size: 50, onTap: onChat!),
          ),
          if (note != null) ...[
            const Line(),
            Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 6), child: Private(note!)),
          ],
          if (main != null) ...[const SizedBox(height: 6), RButton.drive(main!, busy: busy, onTap: onMain)],
        ],
      ),
    );
  }
}

/// A line about who can see what, with a lock.
class Private extends StatelessWidget {
  const Private(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      RIcon(Ic.lock, size: 17, color: context.c.sub),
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
  });
  final RideView ride;
  final String me;
  final bool driving, starting;
  final Future<void> Function() onRefresh;
  final VoidCallback onStart;
  final ValueChanged<Rider> onRider;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = ride, top = MediaQuery.paddingOf(context).top, leaves = r.leaves;
    final day = leaves == null ? '' : dayLabel(leaves),
        when = leaves == null ? '' : '${day.startsWith('To') ? day.toLowerCase() : day} at ${clockLabel(leaves)}';
    final mine = r.rider(me), driver = firstName(r.driverName);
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
                          for (final p in r.riders)
                            PersonRow(
                              name: p.name,
                              verified: p.verified,
                              detail: '${p.seats > 1 ? '${p.seats} seats, gets' : 'Gets'} in at ${placeName(p.from)}',
                              trailing: RIcon(Ic.fwd, size: 19, color: c.sub),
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
                              detail: '${r.vehicle}, your driver',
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

/// How it is outside, in one small line.
class WeatherNote extends StatefulWidget {
  const WeatherNote({super.key, required this.lat, required this.lng});
  final double lat, lng;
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
    return Arrive(
      from: 0,
      child: Pressable(
        onTap: () =>
            Toast.say(context, '${w.label}. Feels like ${w.feelsLikeC.round()}°, wind ${w.windKmh.round()} km/h'),
        label: '${w.temperatureC.round()} degrees, ${w.label}',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RIcon(icon, size: 21, color: c.ink, weight: 2.1),
            const SizedBox(width: 7),
            Text('${w.temperatureC.round()}°', style: T.of(19, 750, color: c.ink, figures: true)),
          ],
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

/// The end of a nonstop ride: everyone gets out here.
Future<bool?> askCollectAll(BuildContext context, List<Rider> who) => showSheet<bool>(
  context,
  builder: (ctx) {
    final c = ctx.c, total = who.fold(0, (n, r) => n + r.fare);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Finish and collect', style: T.heading.copyWith(color: c.ink)),
        const SizedBox(height: 6),
        Text('Everyone gets out here.', style: T.body.copyWith(color: c.sub)),
        const SizedBox(height: 8),
        for (final (i, r) in who.indexed) ...[
          if (i > 0) const Line(),
          PersonRow(
            name: r.name,
            verified: r.verified,
            detail: r.distance > 0 ? '${r.distance.toStringAsFixed(1)} km' : null,
            trailing: Text(rupees(r.fare), style: T.figure(24, color: c.ink)),
          ),
        ],
        const Line(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Row(
            children: [
              Expanded(
                child: Text('Total', style: T.section.copyWith(color: c.ink)),
              ),
              Text(rupees(total), style: T.figure(44, color: c.ink)),
            ],
          ),
        ),
        RButton.drive('I’ve got ${rupees(total)}', onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 14),
        RButton('Not yet', look: Look.outline, onTap: () => Navigator.pop(ctx, false)),
      ],
    );
  },
);

/// The whole trip at once, for a driver who wants to look ahead.
class TripSheet extends StatelessWidget {
  const TripSheet({super.key, required this.ride, required this.onRemove});
  final RideView Function() ride;
  final ValueChanged<Rider> onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = ride(), p = TripPlan.of(r);
    final here = r.riders.where((x) => !x.dropped).toList();
    final taken = here.where((x) => x.boarded).fold(0, (n, x) => n + x.seats);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Trip to ${placeName((r.raw['destination'] ?? '').toString())}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: T.heading.copyWith(color: c.ink),
              ),
            ),
            const SizedBox(width: 10),
            RoundButton(Ic.close, label: 'Close', onTap: () => Navigator.pop(context)),
          ],
        ),
        const SizedBox(height: 18),
        for (final (i, s) in p.stops.indexed) _StopRow(s, now: s == p.current, last: i == p.stops.length - 1),
        const SizedBox(height: 6),
        const Line(),
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 2),
          child: SectionTitle(
            'Riders',
            trailing: Text('$taken of ${r.totalSeats} seats taken', style: T.note.copyWith(color: c.sub)),
          ),
        ),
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
                    look: Look.danger,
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
  const _StopRow(this.stop, {required this.now, required this.last});
  final TripStop stop;
  final bool now, last;

  @override
  Widget build(BuildContext context) {
    final c = context.c, name = firstName(stop.who.name), pick = stop.kind == StopKind.pickup;
    final what = stop.done ? '$name got ${pick ? 'in' : 'out'}' : (pick ? 'Pick up $name' : 'Drop off $name');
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
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(what, style: T.of(17, 650, color: stop.done ? c.sub : c.ink, height: 1.25)),
                  Text(
                    stop.place,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.small.copyWith(color: c.sub),
                  ),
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
