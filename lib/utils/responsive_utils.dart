import 'package:flutter/material.dart';

/// A utility class for handling responsive UI elements across different device sizes
class ResponsiveUtils {
  // This is your reference device size (68.3 mm width, 152.9 mm height)
  // Converting mm to logical pixels (assuming ~160 dpi)
  static const double _referenceWidth = 380.0;  // ~68.3mm at 160dpi
  static const double _referenceHeight = 850.0; // ~152.9mm at 160dpi
  
  // Design breakpoints
  static const double phoneSmall = 360.0;
  static const double phoneMedium = 414.0;
  static const double phoneLarge = 480.0;
  static const double tabletSmall = 600.0;
  static const double tabletMedium = 768.0;
  static const double tabletLarge = 1024.0;

  /// Gets the device screen width
  static double screenWidth(BuildContext context) => MediaQuery.of(context).size.width;
  
  /// Gets the device screen height
  static double screenHeight(BuildContext context) => MediaQuery.of(context).size.height;

  /// Gets the device pixel ratio
  static double pixelRatio(BuildContext context) => MediaQuery.of(context).devicePixelRatio;

  /// Gets the text scaling factor
  static double textScaleFactor(BuildContext context) => MediaQuery.of(context).textScaleFactor;

  /// Determines if the device is in a portrait orientation
  static bool isPortrait(BuildContext context) => 
      MediaQuery.of(context).orientation == Orientation.portrait;

  /// Determines if the device is in a landscape orientation
  static bool isLandscape(BuildContext context) =>
      MediaQuery.of(context).orientation == Orientation.landscape;

  /// Determines if the device is a tablet based on width
  static bool isTablet(BuildContext context) => 
      screenWidth(context) >= tabletSmall;

  /// Determines if the screen should be considered small
  static bool isSmallScreen(BuildContext context) => 
      screenWidth(context) < phoneMedium;

  /// Returns a responsive value based on screen width
  /// proportionally scaled from the reference width
  static double getResponsiveWidth(BuildContext context, double size) {
    double screenWidth = MediaQuery.of(context).size.width;
    return size * (screenWidth / _referenceWidth);
  }
  
  /// Returns a responsive value based on screen height
  /// proportionally scaled from the reference height
  static double getResponsiveHeight(BuildContext context, double size) {
    double screenHeight = MediaQuery.of(context).size.height;
    return size * (screenHeight / _referenceHeight);
  }

  /// Returns a responsive size that scales with both width and height
  static double getResponsiveSize(BuildContext context, double size) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;
    double scaleFactor = (screenWidth / _referenceWidth + screenHeight / _referenceHeight) / 2;
    return size * scaleFactor;
  }

  /// Returns a responsive font size that scales based on the device size
  /// but is constrained within reasonable bounds to prevent too large or too small text
  static double getResponsiveFontSize(BuildContext context, double fontSize) {
    double scaleFactor = MediaQuery.of(context).size.width / _referenceWidth;
    double responsiveSize = fontSize * scaleFactor;
    
    // Apply bounds to prevent extreme scaling
    double minSize = fontSize * 0.8;
    double maxSize = fontSize * 1.2;
    
    return responsiveSize.clamp(minSize, maxSize);
  }

  /// Returns adaptive padding that scales with screen size
  static EdgeInsets getResponsivePadding(
      BuildContext context, {
      double horizontal = 0.0,
      double vertical = 0.0,
      double top = 0.0,
      double bottom = 0.0,
      double left = 0.0,
      double right = 0.0,
      double all = 0.0,
  }) {
    double widthScale = screenWidth(context) / _referenceWidth;
    double heightScale = screenHeight(context) / _referenceHeight;

    // If 'all' is provided, it takes precedence over other parameters
    if (all > 0) {
      return EdgeInsets.all(all * ((widthScale + heightScale) / 2));
    }
    
    return EdgeInsets.fromLTRB(
      left > 0 ? left * widthScale : horizontal * widthScale, 
      top > 0 ? top * heightScale : vertical * heightScale,
      right > 0 ? right * widthScale : horizontal * widthScale, 
      bottom > 0 ? bottom * heightScale : vertical * heightScale,
    );
  }
  
  /// Returns a responsive vertical space
  static SizedBox verticalSpace(BuildContext context, double height) {
    return SizedBox(height: getResponsiveHeight(context, height));
  }
  
  /// Returns a responsive horizontal space
  static SizedBox horizontalSpace(BuildContext context, double width) {
    return SizedBox(width: getResponsiveWidth(context, width));
  }

  /// Returns a responsive radius
  static double getResponsiveRadius(BuildContext context, double radius) {
    double scaleFactor = (screenWidth(context) / _referenceWidth + screenHeight(context) / _referenceHeight) / 2;
    return radius * scaleFactor;
  }

  /// Returns a responsive icon size
  static double getResponsiveIconSize(BuildContext context, double size) {
    double scaleFactor = (screenWidth(context) / _referenceWidth + screenHeight(context) / _referenceHeight) / 2;
    return size * scaleFactor.clamp(0.8, 1.2);
  }
}

/// Extension on [BuildContext] to provide easy access to responsive utilities
extension ResponsiveExtension on BuildContext {
  double get screenWidth => ResponsiveUtils.screenWidth(this);
  double get screenHeight => ResponsiveUtils.screenHeight(this);
  bool get isPortrait => ResponsiveUtils.isPortrait(this);
  bool get isLandscape => ResponsiveUtils.isLandscape(this);
  bool get isTablet => ResponsiveUtils.isTablet(this);
  bool get isSmallScreen => ResponsiveUtils.isSmallScreen(this);
  
  double rWidth(double size) => ResponsiveUtils.getResponsiveWidth(this, size);
  double rHeight(double size) => ResponsiveUtils.getResponsiveHeight(this, size);
  double rSize(double size) => ResponsiveUtils.getResponsiveSize(this, size);
  double rFontSize(double size) => ResponsiveUtils.getResponsiveFontSize(this, size);
  EdgeInsets rPadding({
    double horizontal = 0.0,
    double vertical = 0.0,
    double top = 0.0,
    double bottom = 0.0,
    double left = 0.0,
    double right = 0.0,
  }) => ResponsiveUtils.getResponsivePadding(
    this,
    horizontal: horizontal,
    vertical: vertical,
    top: top,
    bottom: bottom,
    left: left,
    right: right,
  );
  double rRadius(double radius) => ResponsiveUtils.getResponsiveRadius(this, radius);
  double rIconSize(double size) => ResponsiveUtils.getResponsiveIconSize(this, size);
  
  SizedBox vSpace(double height) => ResponsiveUtils.verticalSpace(this, height);
  SizedBox hSpace(double width) => ResponsiveUtils.horizontalSpace(this, width);
}
