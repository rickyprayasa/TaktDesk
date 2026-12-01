part of '../takt_settings_sheet.dart';

// Hardware edition carousel, edition cards and their swatch/rivet details.

class _HardwareEditionsSection extends ConsumerStatefulWidget {
  final DeskPreferencesState prefs;
  final bool isDark;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color panelBgColor;
  final Color borderColor;

  const _HardwareEditionsSection({
    required this.prefs,
    required this.isDark,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.panelBgColor,
    required this.borderColor,
  });

  @override
  ConsumerState<_HardwareEditionsSection> createState() =>
      _HardwareEditionsSectionState();
}

class _HardwareEditionsSectionState
    extends ConsumerState<_HardwareEditionsSection> {
  late final PageController _pageController;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    final initialIndex = HardwareEdition.all.indexWhere(
      (e) => e.type.name == widget.prefs.selectedEdition,
    );
    _currentPage = initialIndex >= 0 ? initialIndex : 0;
    _pageController = PageController(
      initialPage: _currentPage,
      viewportFraction: 0.82,
    );
  }

  @override
  void didUpdateWidget(covariant _HardwareEditionsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.prefs.selectedEdition != widget.prefs.selectedEdition) {
      final newIndex = HardwareEdition.all.indexWhere(
        (e) => e.type.name == widget.prefs.selectedEdition,
      );
      if (newIndex >= 0 &&
          newIndex != _currentPage &&
          _pageController.hasClients) {
        turnToPage(context, _pageController, newIndex,
            duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPrev() {
    if (!_pageController.hasClients || _currentPage <= 0) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    HapticService.selectionClick();
  }

  void _goToNext() {
    if (!_pageController.hasClients || _currentPage >= HardwareEdition.all.length - 1) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    HapticService.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(chassisThemeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section header with title, counter badge, and arrow buttons
        Row(
          children: [
            Flexible(
              flex: 4,
              child: Text(
                'HARDWARE EDITIONS // CHASSIS MATERIALITY',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: widget.secondaryTextColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: Container(
                height: 1.0,
                color: widget.secondaryTextColor.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '[ ${(_currentPage + 1).toString().padLeft(2, '0')} / ${HardwareEdition.all.length.toString().padLeft(2, '0')} ]',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: widget.secondaryTextColor,
              ),
            ),
            const SizedBox(width: 6),
            Semantics(
              label: 'Previous hardware edition',
              button: true,
              enabled: _currentPage > 0,
              excludeSemantics: true,
              child: HardwareRoundButton(
                key: const ValueKey('edition_prev_button'),
                icon: Icons.chevron_left,
                size: 24,
                isDark: widget.isDark,
                onPressed: _currentPage > 0 ? _goToPrev : null,
              ),
            ),
            const SizedBox(width: 2),
            Semantics(
              label: 'Next hardware edition',
              button: true,
              enabled: _currentPage < HardwareEdition.all.length - 1,
              excludeSemantics: true,
              child: HardwareRoundButton(
                key: const ValueKey('edition_next_button'),
                icon: Icons.chevron_right,
                size: 24,
                isDark: widget.isDark,
                onPressed: _currentPage < HardwareEdition.all.length - 1 ? _goToNext : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        HardwareWell(
          isDark: widget.isDark,
          padding: const EdgeInsets.all(14),
          borderColor: widget.borderColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Snapping Carousel of 4 HardwareEdition cards
              SizedBox(
                height: 152,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: HardwareEdition.all.length,
                  onPageChanged: (idx) {
                    setState(() {
                      _currentPage = idx;
                    });
                  },
                  itemBuilder: (context, i) {
                    final ed = HardwareEdition.all[i];
                    final isSel =
                        widget.prefs.selectedEdition == ed.type.name;
                    final isUnl =
                        !ed.isPremium || widget.prefs.isProSimulated;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5.0),
                      child: _EditionCard(
                        edition: ed,
                        isSelected: isSel,
                        isUnlocked: isUnl,
                        isDark: widget.isDark,
                        onTap: () {
                          if (!isUnl) {
                            _showStudioProDialog(
                              context,
                              ref,
                              ed,
                              isDark: widget.isDark,
                              primaryTextColor: widget.primaryTextColor,
                              secondaryTextColor: widget.secondaryTextColor,
                            );
                          } else if (!isSel) {
                            ref
                                .read(
                                    deskPreferencesControllerProvider.notifier)
                                .setHardwareEdition(ed.type);
                            HapticService.selectionClick();
                          } else {
                            HapticService.selectionClick();
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              // Page indicator dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < HardwareEdition.all.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    _PageLamp(
                      key: ValueKey('edition_dot_$i'),
                      lit: _currentPage == i,
                      color: themeState.filamentColor,
                      isDark: widget.isDark,
                    ),
                  ],
                ],
              ),
              if (AppSecurityConfig.showDeveloperTools) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: widget.borderColor),
                const SizedBox(height: 12),
                // SIMULATE STUDIO PRO CLEARANCE switch row (Developer/Internal Test only)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SIMULATE STUDIO PRO CLEARANCE',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0,
                              color: widget.primaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Developer preview override for all hardware finishes',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 9.0,
                              color: widget.secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    HardwareToggle(
                      key: const ValueKey('simulate_pro_switch'),
                      value: widget.prefs.isProSimulated,
                      isDark: widget.isDark,
                      onChanged: (val) {
                        ref
                            .read(deskPreferencesControllerProvider.notifier)
                            .setProSimulated(val);
                      },
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}


/// An edition as a sample plate of its own material: chamfered edges catching the light, the plate's side wall
/// under it, domed screws in the corners, an engraved tier tag, three enamel buttons for its colours, and a key cut
/// from the same plate. Equipped, that key is latched down with its lamp lit (only the lamp lights).
class _EditionCard extends StatelessWidget {
  final HardwareEdition edition;
  final bool isSelected;
  final bool isUnlocked;
  final bool isDark;
  final VoidCallback onTap;

  const _EditionCard({
    required this.edition,
    required this.isSelected,
    required this.isUnlocked,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final plate = isDark ? edition.plateGradientDark : edition.plateGradientLight;
    final canvas = isDark ? edition.darkCanvas : edition.lightCanvas;
    final border = isDark ? edition.darkBorder : edition.lightBorder;
    final rivetColor = isDark ? edition.rivetDark : edition.rivetLight;
    // Light plates (cream, chrome) take dark ink even in the dark finish.
    final darkPlate = Color.lerp(plate.first, plate.last, 0.5)!.computeLuminance() < 0.45;
    final titleColor = darkPlate ? TaktColors.warmBone : const Color(0xFF141618);
    final subtitleColor = darkPlate ? const Color(0xFF9E9B93) : const Color(0xFF2D3139);
    final cap = HardwareCapStyle.fromPlate(plate: plate, canvas: canvas, border: border, dark: darkPlate);
    final radius = BorderRadius.circular(6.0);

    return GestureDetector(
      key: ValueKey('edition_card_${edition.type.name}'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 180,
        margin: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: border, width: 1.0),
          gradient: LinearGradient(colors: plate, begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12), offset: const Offset(0, 3), blurRadius: 5),
            ...slabEdge(plate.last, dark: darkPlate),
          ],
        ),
        child: CustomPaint(
          foregroundPainter: ChassisChamferPainter(
            highlightColor: Colors.white.withValues(alpha: darkPlate ? 0.14 : 0.6),
            shadowColor: Colors.black.withValues(alpha: darkPlate ? 0.35 : 0.12),
            borderRadius: radius,
          ),
          child: Stack(
            children: [
              Positioned(top: 5, left: 5, child: _RivetDot(color: rivetColor, angle: 0.35)),
              Positioned(top: 5, right: 5, child: _RivetDot(color: rivetColor, angle: -0.6)),
              Positioned(bottom: 5, left: 5, child: _RivetDot(color: rivetColor, angle: 1.1)),
              Positioned(bottom: 5, right: 5, child: _RivetDot(color: rivetColor, angle: -0.15)),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(child: _TierTag(premium: edition.isPremium, darkPlate: darkPlate, isDark: isDark)),
                        const SizedBox(width: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SwatchDot(color: edition.needleColor, isDark: darkPlate),
                            const SizedBox(width: 4),
                            _SwatchDot(color: edition.filamentColor, isDark: darkPlate),
                            const SizedBox(width: 4),
                            _SwatchDot(color: edition.accentColor, isDark: darkPlate),
                          ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          edition.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${edition.yearLabel} · ${edition.subtitle}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 8.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.4,
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ),
                    _buildActionKey(cap, titleColor, darkPlate),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey(HardwareCapStyle cap, Color ink, bool darkPlate) {
    final TextStyle label = HardwareKey.labelStyle(color: ink, fontSize: 8.5);
    return SizedBox(
      width: double.infinity,
      child: HardwareKey(
        onPressed: onTap,
        selected: isSelected,
        isDark: darkPlate,
        style: cap,
        lamp: false,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: isSelected
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const HardwarePilotLampDot(),
                  const SizedBox(width: 6),
                  Text('EQUIPPED', style: label),
                ],
              )
            : isUnlocked
                ? Text('EQUIP', style: label)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock, size: 9, color: TaktColors.mutedOchre),
                      const SizedBox(width: 4),
                      Text('LOCKED // PREVIEW 👁', style: label.copyWith(color: TaktColors.mutedOchre)),
                    ],
                  ),
      ),
    );
  }
}

/// The tier tag, engraved into the plate: FREE, or STUDIO PRO in amber ink.
class _TierTag extends StatelessWidget {
  final bool premium;
  final bool darkPlate;
  final bool isDark;

  const _TierTag({required this.premium, required this.darkPlate, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final ink = premium
        ? TaktColors.amberText(darkPlate)
        : (darkPlate ? TaktColors.warmBone.withValues(alpha: 0.85) : const Color(0xFF141618));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3.0),
        // a shallow recess: shaded at the top, a lit lip at the bottom
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: darkPlate ? 0.35 : 0.12), Colors.black.withValues(alpha: darkPlate ? 0.12 : 0.03)],
        ),
        border: Border.all(color: Colors.black.withValues(alpha: darkPlate ? 0.45 : 0.18), width: 0.6),
        boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: darkPlate ? 0.08 : 0.6), offset: const Offset(0, 0.7))],
      ),
      child: Text(
        premium ? 'STUDIO PRO' : 'FREE',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontFamily: 'monospace', fontSize: 7.5, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: ink),
      ),
    );
  }
}

/// The lamp on a latched EQUIPPED key.
class HardwarePilotLampDot extends StatelessWidget {
  const HardwarePilotLampDot({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: [Color.lerp(TaktColors.filamentAmber, Colors.white, 0.6)!, TaktColors.filamentAmber],
          ),
          boxShadow: [BoxShadow(color: TaktColors.filamentAmber.withValues(alpha: 0.8), blurRadius: 4)],
        ),
      );
}

/// A page lamp under the carousel: the edition on show is lit.
class _PageLamp extends StatelessWidget {
  final bool lit;
  final Color color;
  final bool isDark;

  const _PageLamp({super.key, required this.lit, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: lit
                ? [Color.lerp(color, Colors.white, 0.6)!, color]
                : (isDark ? const [Color(0xFF3A3E45), Color(0xFF16181B)] : const [Color(0xFFC9C4B8), Color(0xFF9E998E)]),
          ),
          boxShadow: lit
              ? [BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 4)]
              : [BoxShadow(color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.6), offset: const Offset(0, 0.6))],
        ),
      );
}

/// A domed screw with its slot at its own angle.
class _RivetDot extends StatelessWidget {
  final Color color;
  final double angle;

  const _RivetDot({required this.color, this.angle = 0});

  @override
  Widget build(BuildContext context) {
    final dx = math.sin(angle), dy = math.cos(angle);
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.4, -0.45),
          radius: 0.9,
          colors: [Color.lerp(color, Colors.white, 0.45)!, color, Color.lerp(color, Colors.black, 0.35)!],
          stops: const [0.0, 0.55, 1.0],
        ),
        boxShadow: const [BoxShadow(color: Color(0x55000000), offset: Offset(0, 0.6), blurRadius: 0.8)],
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment(-dx, dy),
          end: Alignment(dx, -dy),
          colors: [
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: 0.45),
            Colors.black.withValues(alpha: 0.45),
            Colors.transparent,
            Colors.transparent,
          ],
          stops: const [0.0, 0.43, 0.43, 0.57, 0.57, 1.0],
        ),
      ),
    );
  }
}

/// A domed enamel button in one of the edition's colours.
class _SwatchDot extends StatelessWidget {
  final Color color;
  final bool isDark;

  const _SwatchDot({required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 0.95,
          colors: [Color.lerp(color, Colors.white, 0.5)!, color, Color.lerp(color, Colors.black, 0.3)!],
          stops: const [0.0, 0.5, 1.0],
        ),
        border: Border.all(color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.25), width: 0.6),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.2), offset: const Offset(0, 0.8), blurRadius: 1)],
      ),
    );
  }
}
