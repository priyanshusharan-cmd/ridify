import '../themed_map_tile_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../screens/chat_screen.dart';
import '../verified_badge.dart';
import '../../utils/snackbar_util.dart';
import 'passenger_tile.dart';
import '../../core/utils.dart';
import '../../core/feature_flags.dart';

class RideStatusPanel extends StatelessWidget {
  /// Before the ride starts the panel fills the screen (no map, no GPS).
  final bool fullScreen;
  final bool isDriver;
  final bool isAccepted;
  final bool isStarted;
  final bool iHaveBoarded;
  final bool iAmArrived;
  final bool iAmDropped;
  final bool canEnd;
  final String otherUserName;
  final String statusText;
  final int currentlyOccupied;
  final int totalCap;
  final Map<String, dynamic>? rideData;
  final List activePassengers;
  final String myName;
  final String myEmail;
  final String rideId;
  final String? processingActionId;
  final VoidCallback onBoardRide;
  final VoidCallback onStartRide;
  final VoidCallback onEndRide;
  final void Function(String) onDropOffPassenger;
  final void Function(String) onConfirmKickPassenger;
  final void Function(String) onDriverArriveForPassenger;

  const RideStatusPanel({
    super.key,
    this.fullScreen = false,
    required this.isDriver,
    required this.isAccepted,
    required this.isStarted,
    required this.iHaveBoarded,
    required this.iAmArrived,
    required this.iAmDropped,
    required this.canEnd,
    required this.otherUserName,
    required this.statusText,
    required this.currentlyOccupied,
    required this.totalCap,
    required this.rideData,
    required this.activePassengers,
    required this.myName,
    required this.myEmail,
    required this.rideId,
    required this.processingActionId,
    required this.onBoardRide,
    required this.onStartRide,
    required this.onEndRide,
    required this.onDropOffPassenger,
    required this.onConfirmKickPassenger,
    required this.onDriverArriveForPassenger,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final panelBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final panelText = isDark ? Colors.white : Colors.black;
    final panelSub = isDark ? Colors.white54 : Colors.grey;

    double minSize = isDriver ? 0.32 : 0.25;
    double maxSize = isDriver
        ? (minSize + (activePassengers.length * 0.13)).clamp(minSize + 0.01, 0.85)
        : minSize + 0.01;

    if (fullScreen) {
      return Container(
        color: panelBg,
        child: rideData == null
            ? const Center(child: CircularProgressIndicator())
            : _buildList(context, null, isDark, panelText, panelSub),
      );
    }

    // The sheet's own scrolling must not reach the screen's pull-to-refresh,
    // otherwise dragging the sheet down can trigger (and stick) a refresh.
    return NotificationListener<ScrollNotification>(
      onNotification: (_) => true,
      child: DraggableScrollableSheet(
      initialChildSize: minSize,
      minChildSize: minSize,
      maxChildSize: maxSize,
      snap: true,
      snapSizes: (isDriver && activePassengers.isNotEmpty) ? [minSize, maxSize] : null,
      builder: (BuildContext context, ScrollController scrollController) {
        if (rideData == null) {
          return Container(
            decoration: BoxDecoration(
              color: panelBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        // Paint the credit with the sheet so it follows every drag frame
        // independently of the weather chip's size and loading state.
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                color: panelBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: _buildList(context, scrollController, isDark, panelText, panelSub),
            ),
            const Positioned(
              top: -2,
              right: 8,
              child: FractionalTranslation(
                translation: Offset(0, -1),
                child: MapAttribution(),
              ),
            ),
          ],
        );
      },
    ),
    );
  }

  Widget _buildList(BuildContext context, ScrollController? scrollController, bool isDark, Color panelText, Color panelSub) {
    return ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ).copyWith(scrollbars: false),
            child: ListView(
              // Full screen: clamping physics so pull-to-refresh springs back cleanly
              // (bouncing physics overscrolls the list itself and can leave it stuck).
              physics: fullScreen
                  ? const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
                  : const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              controller: scrollController,
              padding: fullScreen ? const EdgeInsets.fromLTRB(20, 24, 20, 32) : const EdgeInsets.fromLTRB(20, 10, 20, 20),
              children: [
                // ── Drag handle ──
                if (!fullScreen) Center(
                  child: Container(
                    width: 40, height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black26,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                // ── Header row ──
                Row(children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2C2C2C) : Colors.grey.shade900,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        isAccepted ? (isDriver ? "G" : otherUserName.substring(0, 1).toUpperCase()) : "?",
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isAccepted ? (isDriver ? "Ride Group" : otherUserName) : "Finding Match...",
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: panelText),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isAccepted && !isDriver && rideData?['driverVerificationStatus'] == 'verified') ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 16),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isStarted ? Colors.blue.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: isStarted ? Colors.blue : Colors.green)),
                        const SizedBox(width: 6),
                        Text(statusText, style: TextStyle(color: isStarted ? (isDark ? Colors.blue.shade300 : Colors.blue.shade700) : (isDark ? Colors.green.shade300 : Colors.green.shade700), fontWeight: FontWeight.bold, fontSize: 12)),
                      ]),
                    ),
                  ])),
                  // Rider: Board button
                  if (!isDriver && isAccepted && !iHaveBoarded && !iAmDropped)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (!iAmArrived || processingActionId != null) ? Colors.grey.shade300 : (isDark ? const Color(0xFF1B4332) : Colors.green.shade600),
                        foregroundColor: (!iAmArrived || processingActionId != null) ? Colors.grey.shade600 : Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      onPressed: processingActionId != null ? null : () {
                        if (!iAmArrived) {
                          SnackbarUtil.show(context, "Wait for the driver to arrive", backgroundColor: Colors.orange);
                        } else {
                          onBoardRide();
                        }
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: processingActionId == 'board' ? 0 : 1,
                            child: const Text("Board", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          ),
                          if (processingActionId == 'board')
                            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                        ],
                      ),
                    ),
                  // Driver: Start / End button
                  if (isDriver) ...[
                    if (!isStarted)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: processingActionId != null ? Colors.grey.shade300 : (isDark ? const Color(0xFF1A3A5C) : Colors.blue.shade600),
                          foregroundColor: processingActionId != null ? Colors.grey.shade600 : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        ),
                        onPressed: processingActionId != null ? null : onStartRide,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Opacity(
                              opacity: processingActionId == 'start' ? 0 : 1,
                              child: const Text("Start", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            ),
                            if (processingActionId == 'start')
                              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                          ],
                        ),
                      )
                    else
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (canEnd && processingActionId == null) ? (isDark ? const Color(0xFF5C1A1A) : Colors.red.shade600) : Colors.grey.shade300,
                          foregroundColor: (canEnd && processingActionId == null) ? Colors.white : Colors.grey.shade600,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        ),
                        onPressed: processingActionId != null ? null : () {
                          if (!canEnd) {
                            SnackbarUtil.show(context, "There are passengers still in the car", backgroundColor: Colors.red);
                          } else {
                            onEndRide();
                          }
                        },
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Opacity(
                              opacity: processingActionId == 'end' ? 0 : 1,
                              child: const Text("End", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            ),
                            if (processingActionId == 'end')
                              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                          ],
                        ),
                      ),
                  ],
                ]),
                // ── Trip summary + privacy note (before the ride starts) ──
                if (fullScreen) ...[
                  const SizedBox(height: 20),
                  _TripSummaryCard(rideData: rideData!, myEmail: myEmail.trim().toLowerCase(), isDriver: isDriver, isDark: isDark),
                  const SizedBox(height: 12),
                  _PrivacyNotice(isDriver: isDriver, isDark: isDark),
                ],
                // ── Capacity indicator ──
                if (isDriver) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF252525) : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                    ),
                    child: Row(children: [
                      Icon(Icons.airline_seat_recline_normal, size: 20, color: Colors.blue.shade400),
                      const SizedBox(width: 8),
                      Text("$currentlyOccupied / $totalCap seats occupied", style: TextStyle(color: panelText, fontSize: 14, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ],
                // ── Passengers (revealed when dragged up) ──
                if (isDriver && rideData != null && activePassengers.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text("Passengers", style: TextStyle(fontWeight: FontWeight.bold, color: panelSub, fontSize: 14, letterSpacing: 0.5)),
                  const SizedBox(height: 12),
                  ...activePassengers.map<Widget>((p) {
                    bool isBoarded = (rideData!['boardedPassengers'] ?? []).contains(p);
                    bool isArrived = (rideData!['arrivedAt'] ?? []).contains(p);
                    int neededSeats = ((rideData?['riderDetails']?[p]?['seats']) ?? 1) as int;
                    bool canFit = (currentlyOccupied + neededSeats) <= totalCap;
                    String? pickupAddr = rideData?['riderDetails']?[p]?['pickupLocation'];
                    String? destAddr = rideData?['riderDetails']?[p]?['destination'];
                    String subtitle = isBoarded ? "Boarded ✓" : (isArrived ? "Arrived — waiting to board" : "Picking up soon");
                    String addrText = isBoarded ? (destAddr ?? "") : (pickupAddr ?? "");
                    String displayName = rideData?['riderDetails']?[p]?['riderName'] ?? p.toString();
                    String verificationStatus = rideData?['riderDetails']?[p]?['verificationStatus'] ?? 'none';

                    return PassengerTile(
                      passengerId: p,
                      displayName: displayName,
                      verificationStatus: verificationStatus,
                      subtitle: subtitle,
                      addrText: addrText,
                      isBoarded: isBoarded,
                      isArrived: isArrived,
                      isStarted: isStarted,
                      canFit: canFit,
                      isProcessing: processingActionId == p,
                      isAnyProcessing: processingActionId != null,
                      routePreference: rideData?['routePreference'] ?? 'flexible',
                      isDark: isDark,
                      onDropOff: () => onDropOffPassenger(p),
                      onKick: () => onConfirmKickPassenger(p),
                      onArrive: () => onDriverArriveForPassenger(p),
                    );
                  }),
                ],
                // ── Chat button (always at bottom of list) ──
                if (FeatureFlags.showChatButton) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFF333333) : Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(myName: myName, myEmail: myEmail, otherName: isDriver ? "Group" : otherUserName, rideId: rideId))),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white),
                    label: const Text("Chat", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                ],
              ],
            ),
          );
  }
}

/// From → to, departure time and (for passengers) their own pickup / drop.
class _TripSummaryCard extends StatelessWidget {
  final Map<String, dynamic> rideData;
  final String myEmail;
  final bool isDriver;
  final bool isDark;
  const _TripSummaryCard({required this.rideData, required this.myEmail, required this.isDriver, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final text = isDark ? Colors.white : Colors.black;
    final sub = isDark ? Colors.white54 : Colors.grey.shade600;
    final mine = rideData['riderDetails']?[myEmail];
    final String from = (!isDriver && mine?['pickupLocation'] != null) ? mine['pickupLocation'].toString() : (rideData['pickupLocation'] ?? '').toString();
    final String to = (!isDriver && mine?['destination'] != null) ? mine['destination'].toString() : (rideData['destination'] ?? '').toString();
    final String when = (rideData['departureTime'] ?? '').toString().replaceAll(' at ', ' • ');
    final List passengers = rideData['passengers'] ?? [];
    final int others = isDriver ? passengers.length : passengers.where((p) => p != myEmail).length;

    Widget row(IconData icon, Color color, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 11, color: sub, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
          const SizedBox(height: 2),
          Text(formatAddress(value), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: text, fontWeight: FontWeight.w600)),
        ])),
      ]),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF252525) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        row(Icons.trip_origin, Colors.green, isDriver ? 'START' : 'YOUR PICKUP', from),
        row(Icons.location_on, Colors.red, isDriver ? 'DESTINATION' : 'YOUR DROP', to),
        if (when.isNotEmpty) row(Icons.schedule, Colors.blue, 'DEPARTURE', when),
        if (!isDriver) row(Icons.group_outlined, Colors.blueGrey, 'CO-RIDERS', others == 0 ? 'Just you so far' : '$others other ${others == 1 ? 'rider' : 'riders'}'),
      ]),
    );
  }
}

/// Explains that nobody's live location is shared until the driver starts.
class _PrivacyNotice extends StatelessWidget {
  final bool isDriver;
  final bool isDark;
  const _PrivacyNotice({required this.isDriver, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final color = isDark ? Colors.blue.shade200 : Colors.blue.shade800;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: isDark ? 0.15 : 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.lock_outline, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            isDriver
                ? 'Live location is off. When you tap Start, riders see your car and you see where they are waiting.'
                : 'Live location is off. It turns on when the driver starts the ride: you see the driver, and only the driver sees you until pickup.',
            style: TextStyle(fontSize: 12.5, height: 1.35, color: color, fontWeight: FontWeight.w500),
          ),
        ),
      ]),
    );
  }
}
