import 'package:material_ui/material_ui.dart';

/// Every colour the app uses. Widgets read it through `context.paper`, so a
/// new paper stock only needs a new instance here.
@immutable
class PaperPalette extends ThemeExtension<PaperPalette> {
  const PaperPalette({
    required this.paper,
    required this.raised,
    required this.sunken,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.rule,
    required this.sepia,
    required this.stampRed,
    required this.stampBlue,
    required this.shadow,
    required this.print,
    required this.tape,
    required this.grain,
  });

  /// The page itself.
  final Color paper;

  /// Cut-outs lying on the page.
  final Color raised;

  /// Pressed-in areas: text fields, quotes, the navigation bar.
  final Color sunken;

  final Color ink;
  final Color inkSoft;

  /// Metadata. Still at least 4.5:1 against [paper] in both editions.
  final Color inkFaint;

  final Color rule;
  final Color sepia;
  final Color stampRed;
  final Color stampBlue;
  final Color shadow;

  /// The border of a photograph.
  final Color print;
  final Color tape;

  /// Grain strength, from 0 to 1.
  final double grain;

  static const light = PaperPalette(
    paper: Color(0xFFF5F0E6),
    raised: Color(0xFFFDFAF3),
    sunken: Color(0xFFECE4D4),
    ink: Color(0xFF2B2B2B),
    inkSoft: Color(0xFF51493F),
    inkFaint: Color(0xFF6B6153),
    rule: Color(0xFFCDC1AA),
    sepia: Color(0xFF7A5230),
    stampRed: Color(0xFF9B3A2E),
    stampBlue: Color(0xFF35557A),
    shadow: Color(0x38574632),
    print: Color(0xFFFFFFFF),
    tape: Color(0x99DCC78F),
    grain: 0.55,
  );

  static const aged = PaperPalette(
    paper: Color(0xFF2A2119),
    raised: Color(0xFF342A20),
    sunken: Color(0xFF211A13),
    ink: Color(0xFFEADFC8),
    inkSoft: Color(0xFFCBBCA2),
    inkFaint: Color(0xFFAC9C82),
    rule: Color(0xFF56483A),
    sepia: Color(0xFFD0A36F),
    stampRed: Color(0xFFD08370),
    stampBlue: Color(0xFF9AB4D0),
    shadow: Color(0x73000000),
    print: Color(0xFFD9CDB6),
    tape: Color(0x8C9A8255),
    grain: 0.6,
  );

  @override
  PaperPalette copyWith({double? grain}) => PaperPalette(
    paper: paper,
    raised: raised,
    sunken: sunken,
    ink: ink,
    inkSoft: inkSoft,
    inkFaint: inkFaint,
    rule: rule,
    sepia: sepia,
    stampRed: stampRed,
    stampBlue: stampBlue,
    shadow: shadow,
    print: print,
    tape: tape,
    grain: grain ?? this.grain,
  );

  @override
  PaperPalette lerp(covariant PaperPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return PaperPalette(
      paper: mix(paper, other.paper),
      raised: mix(raised, other.raised),
      sunken: mix(sunken, other.sunken),
      ink: mix(ink, other.ink),
      inkSoft: mix(inkSoft, other.inkSoft),
      inkFaint: mix(inkFaint, other.inkFaint),
      rule: mix(rule, other.rule),
      sepia: mix(sepia, other.sepia),
      stampRed: mix(stampRed, other.stampRed),
      stampBlue: mix(stampBlue, other.stampBlue),
      shadow: mix(shadow, other.shadow),
      print: mix(print, other.print),
      tape: mix(tape, other.tape),
      grain: grain + (other.grain - grain) * t,
    );
  }
}

extension PaperContext on BuildContext {
  PaperPalette get paper => Theme.of(this).extension<PaperPalette>()!;
  TextTheme get type => Theme.of(this).textTheme;
}
