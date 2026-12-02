import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/takt_colors.dart';
import '../../../../app/theme/theme_controller.dart';
import '../../../../app/theme/widgets/hardware_key.dart';
import '../../../../app/theme/widgets/hardware_parts.dart';
import '../../../../core/audio/audio_service.dart';
import '../../../../core/audio/sound_effect.dart';
import '../../../../core/haptics/haptic_service.dart';
import '../../../settings/presentation/settings_controller.dart';
import '../../../settings/presentation/widgets/studio_pro_dialog.dart';
import '../../domain/vinyl_track.dart';
import '../vinyl_controller.dart';
import '../../../../app/motion.dart';

/// Industrial Slide-Out Unified Disc Drawer attached to the bottom of the BRAUN TP-1 Turntable.
///
/// Features a single compact chassis bay with integrated dual-drawer switching:
/// - Drawer 01 (Nature presets, tracks 0..11)
/// - Drawer 02 (Harmonics presets, tracks 12..23)
///
/// Ensures the UI never elongates downwards: when Drawer 02 is opened, Drawer 01
/// is closed/swapped in the exact same 140dp bay slot.
class VinylDiscDrawerWidget extends ConsumerStatefulWidget {
  const VinylDiscDrawerWidget({super.key});

  @override
  ConsumerState<VinylDiscDrawerWidget> createState() => _VinylDiscDrawerWidgetState();
}

class _VinylDiscDrawerWidgetState extends ConsumerState<VinylDiscDrawerWidget> {
  late final PageController _pageController1;
  late final PageController _pageController2;
  int _currentPage1 = 0;
  int _currentPage2 = 0;
  bool _isOpen = false;
  int _activeDrawer = 1;

  @override
  void initState() {
    super.initState();
    // Open on the drawer and page of the selected record (each drawer holds VinylTrack.drawer1Presets.length).
    final initialIndex = ref.read(vinylProvider).selectedTrackIndex;
    final perDrawer = VinylTrack.drawer1Presets.length;
    if (initialIndex < perDrawer) {
      _activeDrawer = 1;
      _currentPage1 = initialIndex.clamp(0, perDrawer - 1);
      _currentPage2 = 0;
    } else {
      _activeDrawer = 2;
      _currentPage1 = 0;
      _currentPage2 = (initialIndex - perDrawer).clamp(0, VinylTrack.drawer2Presets.length - 1);
    }

    _pageController1 = PageController(
      initialPage: _currentPage1,
      viewportFraction: 0.86,
    );
    _pageController2 = PageController(
      initialPage: _currentPage2,
      viewportFraction: 0.86,
    );
  }

  @override
  void dispose() {
    _pageController1.dispose();
    _pageController2.dispose();
    super.dispose();
  }

  void _goToPage1(int page) {
    if (!_pageController1.hasClients) return;
    if (page < 0 || page >= VinylTrack.drawer1Presets.length) return;
    setState(() {
      _currentPage1 = page;
    });
    turnToPage(context, _pageController1, page, duration: const Duration(milliseconds: 240));
  }

  void _goToPage2(int page) {
    if (!_pageController2.hasClients) return;
    if (page < 0 || page >= VinylTrack.drawer2Presets.length) return;
    setState(() {
      _currentPage2 = page;
    });
    turnToPage(context, _pageController2, page, duration: const Duration(milliseconds: 240));
  }

  void _toggleDrawer([int? drawerNumber]) {
    HapticService.selectionClick();
    if (!_isOpen) {
      setState(() {
        if (drawerNumber != null) {
          _activeDrawer = drawerNumber;
        }
        _isOpen = true;
      });
      ref.read(audioServiceProvider).playFoley(SoundEffect.drawerSlide);
    } else if (drawerNumber == null || _activeDrawer == drawerNumber) {
      setState(() {
        _isOpen = false;
      });
      ref.read(audioServiceProvider).playFoley(SoundEffect.drawerLatch);
    } else {
      setState(() {
        _activeDrawer = drawerNumber;
      });
      ref.read(audioServiceProvider).playFoley(SoundEffect.switchClick);
    }
  }

  void _switchDrawer(int drawerNumber) {
    if (_activeDrawer == drawerNumber) return;
    HapticService.selectionClick();
    setState(() {
      _activeDrawer = drawerNumber;
      _isOpen = true;
    });
    ref.read(audioServiceProvider).playFoley(SoundEffect.switchClick);
  }

  @override
  Widget build(BuildContext context) {
    final vinylState = ref.watch(vinylProvider);
    final vinylController = ref.read(vinylProvider.notifier);
    final themeState = ref.watch(chassisThemeProvider);
    final isProSimulated =
        ref.watch(deskPreferencesControllerProvider).isProSimulated;

    final currentTracks = _activeDrawer == 1
        ? VinylTrack.drawer1Presets
        : VinylTrack.drawer2Presets;
    final currentPage = _activeDrawer == 1 ? _currentPage1 : _currentPage2;

    return Container(
      key: const ValueKey('vinyl_disc_drawer_container'),
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: themeState.isDarkMode
            ? const Color(0xFF1E2227)
            : themeState.moduleChassisColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: themeState.borderColor, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. The drawer front: pressed to slide the drawer out or latch it shut; its lamp is lit while it is out.
          Semantics(
            button: true,
            expanded: _isOpen,
            label: 'Toggle record drawer',
            child: HardwareDrawerFront(
              key: const ValueKey('vinyl_drawer_1_handle'),
              label: 'RECORD DRAWER // ${VinylTrack.presets.length} DISCS ${_isOpen ? '▲' : '▾'}',
              open: _isOpen,
              onPressed: () => _toggleDrawer(),
              isDark: themeState.isDarkMode,
              cap: HardwareCapStyle.fromChassis(themeState),
              ink: themeState.chassisTextColor,
              screwColor: themeState.rivetColor,
              accent: themeState.isDarkMode ? themeState.filamentColor : const Color(0xFFC86000),
              screwLeftKey: const ValueKey('vinyl_drawer_rivet_left'),
              screwRightKey: const ValueKey('vinyl_drawer_rivet_right'),
            ),
          ),

          // 2. Expandable Sliding Interior Bay (Fixed height, mutually exclusive 6-disc view)
          AnimatedSize(
            duration: motion(context, const Duration(milliseconds: 280)),
            curve: Curves.easeInOutCubic,
            child: _isOpen
                ? Container(
                    key: ValueKey('vinyl_drawer_${_activeDrawer}_interior_bay'),
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: themeState.borderColor.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        right: BorderSide(
                          color: themeState.borderColor.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Interior Header Strip: Segment Rocker Selectors + Pagination Counter + Chevrons
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _buildDrawerSelectorPill(
                                        key: const ValueKey(
                                          'vinyl_drawer_segment_1',
                                        ),
                                        drawerNumber: 1,
                                        label: '01 · NATURE',
                                        isActive: _activeDrawer == 1,
                                        themeState: themeState,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: _buildDrawerSelectorPill(
                                        key: const ValueKey(
                                          'vinyl_drawer_segment_2',
                                        ),
                                        drawerNumber: 2,
                                        label: '02 · HARMONICS',
                                        isActive: _activeDrawer == 2,
                                        themeState: themeState,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '[ ${(currentPage + 1).toString().padLeft(2, '0')} / ${currentTracks.length.toString().padLeft(2, '0')} ]',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w700,
                                      color: themeState.chassisMutedTextColor,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  InkWell(
                                    key: ValueKey(
                                      'drawer_${_activeDrawer}_prev_disc',
                                    ),
                                    onTap: (_activeDrawer == 1)
                                        ? (_currentPage1 > 0
                                            ? () => _goToPage1(_currentPage1 - 1)
                                            : null)
                                        : (_currentPage2 > 0
                                            ? () => _goToPage2(_currentPage2 - 1)
                                            : null),
                                    borderRadius: BorderRadius.circular(3),
                                    child: Padding(
                                      // ~29 dp touch target (was ~17).
                                      padding: const EdgeInsets.all(7),
                                      child: Icon(
                                        Icons.chevron_left,
                                        size: 15,
                                        semanticLabel: 'Previous record',
                                        color: ((_activeDrawer == 1
                                                    ? _currentPage1
                                                    : _currentPage2) >
                                                0)
                                            ? themeState.chassisTextColor
                                            : themeState.chassisMutedTextColor
                                                .withValues(alpha: 0.35),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    key: ValueKey(
                                      'drawer_${_activeDrawer}_next_disc',
                                    ),
                                    onTap: (_activeDrawer == 1)
                                        ? (_currentPage1 <
                                                VinylTrack.drawer1Presets.length - 1
                                            ? () => _goToPage1(_currentPage1 + 1)
                                            : null)
                                        : (_currentPage2 <
                                                VinylTrack.drawer2Presets.length - 1
                                            ? () => _goToPage2(_currentPage2 + 1)
                                            : null),
                                    borderRadius: BorderRadius.circular(3),
                                    child: Padding(
                                      padding: const EdgeInsets.all(7),
                                      child: Icon(
                                        Icons.chevron_right,
                                        size: 15,
                                        semanticLabel: 'Next record',
                                        color: ((_activeDrawer == 1
                                                    ? _currentPage1
                                                    : _currentPage2) <
                                                currentTracks.length - 1)
                                            ? themeState.chassisTextColor
                                            : themeState.chassisMutedTextColor
                                                .withValues(alpha: 0.35),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Horizontal Album Sleeves Carousel (6 discs)
                        SizedBox(
                          height: 140,
                          child: PageView.builder(
                            key: PageStorageKey(
                              'vinyl_drawer_${_activeDrawer}_pageview',
                            ),
                            controller: _activeDrawer == 1
                                ? _pageController1
                                : _pageController2,
                            itemCount: currentTracks.length,
                            onPageChanged: (idx) {
                              setState(() {
                                if (_activeDrawer == 1) {
                                  _currentPage1 = idx;
                                } else {
                                  _currentPage2 = idx;
                                }
                              });
                            },
                            itemBuilder: (context, index) {
                              final track = currentTracks[index];
                              final isSelected =
                                  vinylState.selectedTrackIndex == track.index;
                              final isUnlocked =
                                  !track.isPremium || isProSimulated;

                              final pager = _activeDrawer == 1 ? _pageController1 : _pageController2;
                              // Only the record in front shows its title and key; its neighbours, peeking in at the
                              // edges, show just their sleeves (their labels and keys would read as stray buttons).
                              return AnimatedBuilder(
                                animation: pager,
                                builder: (context, _) {
                                  final page = pager.hasClients && pager.position.haveDimensions
                                      ? (pager.page ?? currentPage.toDouble())
                                      : currentPage.toDouble();
                                  final front = (1 - (page - index).abs() * 1.8).clamp(0.0, 1.0);
                                  return _CompactRecordSleeveCard(
                                    key: ValueKey('record_sleeve_${track.index}'),
                                    infoOpacity: front,
                                    track: track,
                                    isSelected: isSelected,
                                    isUnlocked: isUnlocked,
                                    isDark: themeState.isDarkMode,
                                    chassisColor: themeState.moduleChassisColor,
                                    borderColor: themeState.borderColor,
                                    chassisTextColor: themeState.chassisTextColor,
                                    chassisMutedTextColor:
                                        themeState.chassisMutedTextColor,
                                    cap: HardwareCapStyle.fromChassis(themeState),
                                    lampColor: themeState.isDarkMode
                                        ? themeState.filamentColor
                                        : const Color(0xFFC86000),
                                    onSelect: () {
                                      vinylController.selectTrack(
                                        track.index,
                                        isPro: isProSimulated,
                                      );
                                    },
                                    onUnlockTap: () {
                                      showStudioProDialog(
                                        context,
                                        ref,
                                        track: track,
                                        isDark: themeState.isDarkMode,
                                        primaryTextColor:
                                            themeState.chassisTextColor,
                                        secondaryTextColor:
                                            themeState.chassisMutedTextColor,
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerSelectorPill({
    required Key key,
    required int drawerNumber,
    required String label,
    required bool isActive,
    required ChassisThemeState themeState,
  }) {
    // A radio key: the chosen drawer's key stays down and its lamp is lit.
    return HardwareKey(
      key: key,
      onPressed: () => _switchDrawer(drawerNumber),
      selected: isActive,
      isDark: themeState.isDarkMode,
      style: HardwareCapStyle.fromChassis(themeState),
      haptic: false,
      height: 21,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: SizedBox(
        height: 19.4,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HardwareLed(
              lit: isActive,
              isDark: themeState.isDarkMode,
              color: themeState.isDarkMode ? themeState.filamentColor : const Color(0xFFC86000),
              size: 4.5,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: themeState.chassisTextColor.withValues(alpha: isActive ? 0.95 : 0.7),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One record in the drawer, as it stands in a crate: its printed sleeve (the label's colour, a pattern of its own,
/// the catalogue number) with the record pulled half out of it, and a key to put it on the platter. The record on the
/// platter leaves its sleeve empty and its key latched down, lamp lit.
class _CompactRecordSleeveCard extends StatelessWidget {
  final VinylTrack track;
  final bool isSelected;
  final bool isUnlocked;
  final bool isDark;
  final Color chassisColor;
  final Color borderColor;
  final Color chassisTextColor;
  final Color chassisMutedTextColor;
  final HardwareCapStyle cap;
  final Color lampColor;
  final VoidCallback onSelect;
  final VoidCallback onUnlockTap;

  /// 1 for the record in front; fades to 0 for a neighbour peeking in at the edge of the drawer.
  final double infoOpacity;

  const _CompactRecordSleeveCard({
    super.key,
    this.infoOpacity = 1.0,
    required this.track,
    required this.isSelected,
    required this.isUnlocked,
    required this.isDark,
    required this.chassisColor,
    required this.borderColor,
    required this.chassisTextColor,
    required this.chassisMutedTextColor,
    required this.cap,
    required this.lampColor,
    required this.onSelect,
    required this.onUnlockTap,
  });

  /// Ink printed on the sleeve: light on dark prints, dark on light ones.
  Color get _sleeveInk =>
      track.labelColor.computeLuminance() < 0.32 ? const Color(0xFFF1ECE2) : const Color(0xFF1F1D1A);

  @override
  Widget build(BuildContext context) {
    final ink = _sleeveInk;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The sleeve and its record. Always the same width, so the title beside it stays put whether the record is
          // in its sleeve or on the platter.
          SizedBox(
            width: 140,
            height: 104,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SleevePainter(
                      color: track.labelColor,
                      variant: track.index % 3,
                      withRecord: !isSelected,
                      isDark: isDark,
                    ),
                  ),
                ),
                Positioned(
                  left: 7,
                  top: 7,
                  child: Text(
                    track.catalogId,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: ink.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                Positioned(
                  left: 7,
                  bottom: 7,
                  child: Text(
                    'ZYKL · 33⅓',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 7,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: ink.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // What is on it, and the key: only for the record in front.
          Expanded(
            child: IgnorePointer(
              ignoring: infoOpacity < 0.5,
              child: Opacity(
                opacity: infoOpacity,
                child: SizedBox(
              height: 128,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.isPremium ? 'STUDIO PRO' : '33 RPM // HI-FI',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: track.isPremium ? TaktColors.amberText(isDark) : chassisMutedTextColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      track.name.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: chassisTextColor,
                      ),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    track.subtitle,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 8,
                      color: chassisMutedTextColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  _buildActionButton(context),
                ],
              ),
            ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _keyLabel(String text, {bool lamp = false, bool lit = false, IconData? icon}) => SizedBox(
        height: 22.4,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (lamp) ...[
              HardwareLed(lit: lit, isDark: isDark, color: lampColor, size: 4.5),
              const SizedBox(width: 5),
            ],
            if (icon != null) ...[
              Icon(icon, size: 10, color: chassisTextColor.withValues(alpha: 0.8)),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: chassisTextColor.withValues(alpha: lit ? 0.95 : 0.8),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildActionButton(BuildContext context) {
    if (isSelected) {
      // Latched down while this record is on the platter.
      return HardwareKey(
        onPressed: null,
        selected: true,
        isDark: isDark,
        style: cap,
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: _keyLabel('ON PLATTER', lamp: true, lit: true),
      );
    }
    if (!isUnlocked) {
      return HardwareKey(
        key: ValueKey('locked_track_button_${track.index}'),
        onPressed: onUnlockTap,
        isDark: isDark,
        style: cap,
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: _keyLabel('STUDIO PRO 🔒'),
      );
    }
    return HardwareKey(
      key: ValueKey('load_track_button_${track.index}'),
      onPressed: onSelect,
      isDark: isDark,
      style: cap,
      // loading the record makes its own sound
      haptic: false,
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: _keyLabel('LOAD TO PLATTER', lamp: true),
    );
  }
}

/// A record sleeve standing in the drawer, printed in the record's colour with one of three patterns, and the record
/// pulled half out of its open right edge (unless it is on the platter).
class _SleevePainter extends CustomPainter {
  final Color color;
  final int variant;
  final bool withRecord;
  final bool isDark;

  const _SleevePainter({required this.color, required this.variant, required this.withRecord, required this.isDark});

  static const double _side = 100;

  @override
  void paint(Canvas canvas, Size size) {
    final jacket = Rect.fromLTWH(0, (size.height - _side) / 2, _side, _side);

    // The record, pulled out to the right: its shadow on the drawer floor, the vinyl, a glimpse of its label.
    if (withRecord) {
      final c = Offset(jacket.right - 12, jacket.center.dy);
      const r = 47.0;
      canvas.drawCircle(
        c + const Offset(1.5, 3),
        r,
        Paint()
          ..color = Colors.black.withValues(alpha: isDark ? 0.55 : 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFF111214));
      final grooves = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = Colors.white.withValues(alpha: 0.06);
      for (var g = r - 3; g > r * 0.42; g -= 3.2) {
        canvas.drawCircle(c, g, grooves);
      }
      // the grooves' light, towards the top left
      canvas.drawCircle(
        c,
        r - 1,
        Paint()
          ..shader = SweepGradient(
            // lobes towards the light (under the sleeve) and away from it (bottom right, in view)
            colors: [
              Colors.transparent,
              Colors.white.withValues(alpha: 0.11),
              Colors.transparent,
              Colors.transparent,
              Colors.white.withValues(alpha: 0.12),
              Colors.transparent,
              Colors.transparent,
            ],
            stops: const [0.0, 0.125, 0.25, 0.5, 0.625, 0.75, 1.0],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
      canvas.drawCircle(c, r * 0.36, Paint()..color = color);
      canvas.drawCircle(
        c,
        r * 0.36,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = Colors.black.withValues(alpha: 0.3),
      );
      canvas.drawCircle(c, 2.2, Paint()..color = const Color(0xFF0A0A0B));
      canvas.drawCircle(
        c,
        r - 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.16),
      );
    }

    // The sleeve: card stock with a little thickness, its shadow on the record and the drawer floor.
    final rr = RRect.fromRectAndRadius(jacket, const Radius.circular(2));
    canvas.drawRRect(
      rr.shift(const Offset(1.2, 2.6)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.6 : 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6),
    );
    canvas.drawRRect(rr.shift(const Offset(0, 1.2)), Paint()..color = Color.lerp(color, Colors.black, 0.55)!);
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(
      jacket,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, 0.12)!, color, Color.lerp(color, Colors.black, 0.2)!],
        ).createShader(jacket),
    );
    _paintArt(canvas, jacket);
    // Printed card stock: a matte sheen from the top left, worn along the edges.
    canvas.drawRect(
      jacket,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: 0.16), Colors.transparent, Colors.black.withValues(alpha: 0.12)],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(jacket),
    );
    canvas.restore();
    canvas.drawRRect(
      rr.deflate(0.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.18),
    );
    // The open edge the record slides out of.
    canvas.drawLine(
      Offset(jacket.right - 0.6, jacket.top + 3),
      Offset(jacket.right - 0.6, jacket.bottom - 3),
      Paint()
        ..strokeWidth = 1.0
        ..color = Colors.black.withValues(alpha: 0.35),
    );
  }

  /// One of three printed patterns, in tints of the sleeve's own colour.
  void _paintArt(Canvas canvas, Rect j) {
    final light = Color.lerp(color, Colors.white, 0.32)!;
    final dark = Color.lerp(color, Colors.black, 0.3)!;
    switch (variant) {
      case 0:
        // Concentric rings off the lower right corner.
        final c = j.bottomRight + const Offset(-22, -24);
        for (var i = 0; i < 6; i++) {
          canvas.drawCircle(
            c,
            12.0 + i * 9,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = (i.isEven ? light : dark).withValues(alpha: 0.55),
          );
        }
      case 1:
        // A rising half sun over bars.
        canvas.drawCircle(j.center + const Offset(10, 18), 30, Paint()..color = light.withValues(alpha: 0.75));
        for (var i = 0; i < 4; i++) {
          canvas.drawRect(
            Rect.fromLTWH(j.left, j.center.dy + 18 + i * 7, j.width, 3.2),
            Paint()..color = dark.withValues(alpha: 0.7),
          );
        }
      default:
        // Diagonal stripes across a dark field.
        final stripe = Paint()
          ..strokeWidth = 6
          ..color = light.withValues(alpha: 0.4);
        for (var x = -j.height; x < j.width; x += 16) {
          canvas.drawLine(
            Offset(j.left + x, j.bottom),
            Offset(j.left + x + j.height, j.top),
            stripe,
          );
        }
        canvas.drawCircle(j.center + const Offset(16, 6), 16, Paint()..color = dark.withValues(alpha: 0.8));
    }
  }

  @override
  bool shouldRepaint(covariant _SleevePainter old) =>
      old.color != color || old.variant != variant || old.withRecord != withRecord || old.isDark != isDark;
}
