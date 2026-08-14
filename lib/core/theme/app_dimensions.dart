import 'package:flutter/material.dart';

/// Centralized dimensions, paddings, margins, border radii, and font sizes.
class AppDimensions {
  // Padding & Margin Spacing
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;

  // Spacing helper constants for EdgeInsets
  static const EdgeInsets paddingAllXS = EdgeInsets.all(xs);
  static const EdgeInsets paddingAllSM = EdgeInsets.all(sm);
  static const EdgeInsets paddingAllMD = EdgeInsets.all(md);
  static const EdgeInsets paddingAllLG = EdgeInsets.all(lg);
  static const EdgeInsets paddingAllXL = EdgeInsets.all(xl);
  static const EdgeInsets paddingAllXXL = EdgeInsets.all(xxl);

  static const EdgeInsets paddingHorizontalSM = EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets paddingHorizontalMD = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets paddingHorizontalLG = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets paddingHorizontalXL = EdgeInsets.symmetric(horizontal: xl);

  static const EdgeInsets paddingVerticalXS = EdgeInsets.symmetric(vertical: xs);
  static const EdgeInsets paddingVerticalSM = EdgeInsets.symmetric(vertical: sm);
  static const EdgeInsets paddingVerticalMD = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets paddingVerticalLG = EdgeInsets.symmetric(vertical: lg);

  // Border Radius
  static const double radiusXS = 4.0;
  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 20.0;
  static const double radiusXXL = 24.0;
  static const double radiusCircle = 100.0;

  static BorderRadius radiusXSBorder = BorderRadius.circular(radiusXS);
  static BorderRadius radiusSMBorder = BorderRadius.circular(radiusSM);
  static BorderRadius radiusMDBorder = BorderRadius.circular(radiusMD);
  static BorderRadius radiusLGBorder = BorderRadius.circular(radiusLG);
  static BorderRadius radiusXLBorder = BorderRadius.circular(radiusXL);
  static BorderRadius radiusXXLBorder = BorderRadius.circular(radiusXXL);
  static BorderRadius radiusCircleBorder = BorderRadius.circular(radiusCircle);

  // Font Sizes
  static const double fontXS = 10.0;
  static const double fontSM = 12.0;
  static const double fontMD = 14.0;
  static const double fontLG = 16.0;
  static const double fontXL = 18.0;
  static const double fontXXL = 20.0;
  static const double fontTitle = 24.0;
  static const double fontHeader = 32.0;

  // Icon Sizes
  static const double iconXS = 14.0;
  static const double iconSM = 18.0;
  static const double iconMD = 24.0;
  static const double iconLG = 32.0;
  static const double iconXL = 40.0;
}
