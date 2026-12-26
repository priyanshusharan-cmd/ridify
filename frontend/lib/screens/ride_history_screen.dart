import 'package:flutter/material.dart';
import '../core/past_ride.dart';
import '../core/ride_view.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/pieces.dart';
import '../ui/refresh.dart';
import '../ui/tokens.dart';
import 'done_page.dart' show Fact;

/// Every ride that is over, and what they added up to.
class RideHistoryScreen extends StatelessWidget {
  const RideHistoryScreen({
    super.key,
    required this.userName,
    required this.userEmail,
    required this.allRides,
    this.onRefresh,
  });
  final String userName, userEmail;
  final List<dynamic> allRides;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final past = PastRide.all(allRides, userEmail);
    final done = past.where((p) => p.happened);
    final earned = done.where((p) => p.drove).fold(0, (n, p) => n + p.money),
        spent = done.where((p) => !p.drove).fold(0, (n, p) => n + p.money);
    return RefreshPage(
      onRefresh: onRefresh ?? () async {},
      top: MediaQuery.paddingOf(context).top,
      slivers: [
        const SliverToBoxAdapter(child: BigTitle('History')),
        if (past.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Blank(
                icon: Ic.receipt,
                title: 'No rides yet',
                text: 'Rides you finish will be listed here, with what you earned and spent.',
              ),
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(child: Fact('Earned', rupees(earned))),
                  Expanded(child: Fact('Spent', rupees(spent))),
                  Expanded(child: Fact('Rides', '${done.length}')),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 16),
            sliver: SliverList.builder(
              itemCount: past.length,
              itemBuilder: (_, i) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _PastCard(past[i])),
            ),
          ),
        ],
      ],
    );
  }
}

class _PastCard extends StatelessWidget {
  const _PastCard(this.past);
  final PastRide past;

  @override
  Widget build(BuildContext context) {
    final c = context.c, p = past, ok = p.happened, leaves = p.ride.leaves;
    final people = p.rode.length + (p.drove ? p.left.length : 0);
    final when = [
      if (leaves != null) dayLabel(leaves),
      if (leaves != null) clockLabel(leaves),
      if (p.km > 0) '${p.km.toStringAsFixed(1)} km',
    ].join(', ');
    return RCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RIcon(p.drove ? Ic.car : Ic.user, size: 19, color: c.sub),
              const SizedBox(width: 9),
              Expanded(
                child: Text(p.drove ? 'You drove' : 'You rode', style: T.note.copyWith(color: c.sub)),
              ),
              Text(
                ok ? '${p.drove ? '+' : ''}${rupees(p.money)}' : rupees(p.price),
                style: T
                    .figure(24, color: ok ? (p.drove ? c.go : c.ink) : c.sub)
                    .copyWith(decoration: ok ? null : TextDecoration.lineThrough),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: '${placeName(p.from)} to ${placeName(p.to)}',
            excludeSemantics: true,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    placeName(p.from),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.of(17, 700, color: ok ? c.ink : c.sub),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: RIcon(Ic.fwd, size: 15, color: c.sub, weight: 2.3),
                ),
                Flexible(
                  child: Text(
                    placeName(p.to),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.of(17, 700, color: ok ? c.ink : c.sub),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(when, style: T.small.copyWith(color: c.sub)),
          const SizedBox(height: 13),
          const Line(),
          SizedBox(
            height: 56,
            child: Row(
              children: [
                RIcon(
                  ok ? Ic.check : (p.outcome == Outcome.expired ? Ic.clock : Ic.close),
                  size: 17,
                  color: ok ? c.go : (p.outcome == Outcome.expired ? c.sub : c.bad),
                  weight: 2.5,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    p.outcome.label,
                    style: T.of(15, 700, color: ok ? c.go : (p.outcome == Outcome.expired ? c.sub : c.bad)),
                  ),
                ),
                if (people > 0)
                  RButton(
                    p.drove ? '$people rider${people == 1 ? '' : 's'}' : 'Who travelled',
                    icon: Ic.users,
                    look: Look.quiet,
                    height: 42,
                    fontSize: 15,
                    expand: false,
                    onTap: () => _who(context),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _who(BuildContext context) {
    final p = past, leaves = p.ride.leaves;
    showSheet<void>(
      context,
      builder: (ctx) {
        final c = ctx.c;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Who travelled', style: T.heading.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(
              '${placeName(p.from)} to ${placeName(p.to)}${leaves == null ? '' : ', ${dayLabel(leaves)}'}',
              style: T.note.copyWith(color: c.sub),
            ),
            const SizedBox(height: 8),
            if (!p.drove)
              PersonRow(name: p.ride.driverName, verified: p.ride.driverVerified, detail: 'Driver, ${p.ride.vehicle}'),
            for (final (i, r) in p.rode.indexed) ...[
              if (i > 0 || !p.drove) const Line(),
              PersonRow(
                name: r.name,
                verified: r.verified,
                detail: '${r.seats} seat${r.seats == 1 ? '' : 's'}',
                trailing: p.drove ? Text(rupees(r.fare), style: T.figure(23, color: c.ink)) : null,
              ),
            ],
            if (p.drove)
              for (final r in p.left) ...[
                const Line(),
                Opacity(
                  opacity: .62,
                  child: PersonRow(
                    name: r.name,
                    verified: r.verified,
                    detail: 'Removed',
                    trailing: Text('₹0', style: T.figure(23, color: c.ink)),
                  ),
                ),
              ],
            const SizedBox(height: 18),
            RButton('Done', onTap: () => Navigator.pop(ctx)),
          ],
        );
      },
    );
  }
}
