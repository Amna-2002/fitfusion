import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../responsive_utils.dart';

class AppTheme {
  // Main Colors
  static const Color primaryColor = Color.fromARGB(
    255,
    42,
    10,
    86,
  ); // Deep purple
  static const Color accentColor = Color(0xFF03DAC6); // Teal
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color gray = Colors.grey;
  static const Color errorColor = Color(0xFFCF6679); // Reddish pink

  // Dark theme colors
  static const Color darkBackgroundColor = Color(0xFF121212);
  static const Color darkSurfaceColor = Color(0xFF1E1E1E);
  static const Color darkCardColor = Color(0xFF252525);
  static const Color darkTextColor = Color(0xFFE8EAED);
  static const Color darkIconColor = Color(0xFFBDC1C6);
  static const Color darkPrimaryVariant = Color(0xFF3700B3);
  static const Color darkSecondaryVariant = Color(0xFF018786);

  // Light theme colors (expanded to match dark theme detail)
  static const Color lightBackgroundColor = Color(0xFFF8F9FA);
  static const Color lightSurfaceColor = Colors.white;
  static const Color lightCardColor = Colors.white;
  static const Color lightTextColor = Color(0xFF202124);
  static const Color lightIconColor = Color(0xFF5F6368);
  static const Color lightPrimaryVariant = Color(0xFF3700B3);
  static const Color lightSecondaryVariant = Color(0xFF018786);
  static const Color surfaceLight = Color(0xFFF5F7FA);

  // Additional colors
  static const Color successColor = Color(0xFF4CAF50);
  static const Color warningColor = Color(0xFFFFC107);
  static const Color infoColor = Color(0xFF2196F3);
  static const Color textSecondaryLight = Color(0xFF5F6368);
  static const Color textSecondaryDark = Color(0xFFABB3C5);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryColor, darkPrimaryVariant],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Shadows
  static final List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.2),
      spreadRadius: 0,
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  // Font selection - using Montserrat as the primary font (good for gym/fitness apps)
  // With Oswald as a strong, impactful secondary font for headings
  static final _baseTextTheme = GoogleFonts.poppinsTextTheme();
  static final _headingFont = GoogleFonts.oswald();

  static TextTheme _buildLightTextTheme() {
    return _baseTextTheme.copyWith(
      displayLarge: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 32,
      ),
      displayMedium: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 28,
      ),
      displaySmall: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 24,
      ),
      headlineLarge: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 22,
      ),
      headlineMedium: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
      headlineSmall: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.w600,
        fontSize: 18,
      ),
      titleLarge: GoogleFonts.montserrat(
        color: lightTextColor,
        fontWeight: FontWeight.w600,
        fontSize: 16,
      ),
      titleMedium: GoogleFonts.montserrat(
        color: lightTextColor,
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
      bodyLarge: GoogleFonts.montserrat(color: lightTextColor, fontSize: 16),
      bodyMedium: GoogleFonts.montserrat(color: lightTextColor, fontSize: 14),
      bodySmall: GoogleFonts.montserrat(
        color: lightTextColor.withOpacity(0.7),
        fontSize: 12,
      ),
    );
  }
  
  /// Builds a responsive light text theme that adapts to the screen size
  static TextTheme buildResponsiveLightTextTheme(BuildContext context) {
    return _buildLightTextTheme().copyWith(
      displayLarge: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 32),
      ),
      displayMedium: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 28),
      ),
      displaySmall: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 24),
      ),
      headlineLarge: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 22),
      ),
      headlineMedium: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
      ),
      headlineSmall: _headingFont.copyWith(
        color: lightTextColor,
        fontWeight: FontWeight.w600,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 18),
      ),
      titleLarge: GoogleFonts.montserrat(
        color: lightTextColor,
        fontWeight: FontWeight.w600,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
      ),
      titleMedium: GoogleFonts.montserrat(
        color: lightTextColor,
        fontWeight: FontWeight.w500,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
      ),
      bodyLarge: GoogleFonts.montserrat(
        color: lightTextColor, 
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
      ),
      bodyMedium: GoogleFonts.montserrat(
        color: lightTextColor, 
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
      ),
      bodySmall: GoogleFonts.montserrat(
        color: lightTextColor.withOpacity(0.7),
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
      ),
    );
  }

  static TextTheme _buildDarkTextTheme() {
    return _baseTextTheme.copyWith(
      displayLarge: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 32,
      ),
      displayMedium: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 28,
      ),
      displaySmall: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 24,
      ),
      headlineLarge: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 22,
      ),
      headlineMedium: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
      headlineSmall: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.w600,
        fontSize: 18,
      ),
      titleLarge: GoogleFonts.montserrat(
        color: darkTextColor,
        fontWeight: FontWeight.w600,
        fontSize: 16,
      ),
      titleMedium: GoogleFonts.montserrat(
        color: darkTextColor,
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
      bodyLarge: GoogleFonts.montserrat(color: darkTextColor, fontSize: 16),
      bodyMedium: GoogleFonts.montserrat(color: darkTextColor, fontSize: 14),
      bodySmall: GoogleFonts.montserrat(
        color: darkTextColor.withOpacity(0.7),
        fontSize: 12,
      ),
    );
  }
  
  /// Builds a responsive dark text theme that adapts to the screen size
  static TextTheme buildResponsiveDarkTextTheme(BuildContext context) {
    return _buildDarkTextTheme().copyWith(
      displayLarge: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 32),
      ),
      displayMedium: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 28),
      ),
      displaySmall: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 24),
      ),
      headlineLarge: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 22),
      ),
      headlineMedium: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
      ),
      headlineSmall: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.w600,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 18),
      ),
      titleLarge: GoogleFonts.montserrat(
        color: darkTextColor,
        fontWeight: FontWeight.w600,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
      ),
      titleMedium: GoogleFonts.montserrat(
        color: darkTextColor,
        fontWeight: FontWeight.w500,
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
      ),
      bodyLarge: GoogleFonts.montserrat(
        color: darkTextColor, 
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
      ),
      bodyMedium: GoogleFonts.montserrat(
        color: darkTextColor, 
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
      ),
      bodySmall: GoogleFonts.montserrat(
        color: darkTextColor.withOpacity(0.7),
        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
      ),
    );
  }

  /// Gets a responsive light theme based on the context
  static ThemeData getResponsiveLightTheme(BuildContext context) {
    return ThemeData(
      textTheme: buildResponsiveLightTextTheme(context),
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: lightBackgroundColor,
      cardColor: lightCardColor,
      shadowColor: Colors.black12,
      dividerColor: Colors.black12,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        primaryContainer: lightPrimaryVariant,
        secondary: accentColor,
        secondaryContainer: lightSecondaryVariant,
        surface: lightSurfaceColor,
        background: lightBackgroundColor,
        error: errorColor,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: lightTextColor,
        onBackground: lightTextColor,
        onError: Colors.white,
        brightness: Brightness.light,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: _headingFont.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
        ),
      ),
    );
  }
  
  /// Gets a responsive dark theme based on the context
  static ThemeData getResponsiveDarkTheme(BuildContext context) {
    return ThemeData(
      textTheme: buildResponsiveDarkTextTheme(context),
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: darkBackgroundColor,
      cardColor: darkCardColor,
      shadowColor: Colors.white12,
      dividerColor: Colors.white12,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        primaryContainer: darkPrimaryVariant,
        secondary: accentColor,
        secondaryContainer: darkSecondaryVariant,
        surface: darkSurfaceColor,
        background: darkBackgroundColor,
        error: errorColor,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: darkTextColor,
        onBackground: darkTextColor,
        onError: Colors.white,
        brightness: Brightness.dark,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkSurfaceColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: _headingFont.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
        ),
      ),
    );
  }
  
  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: lightBackgroundColor,
    cardColor: lightCardColor,
    shadowColor: Colors.black12,
    dividerColor: Colors.black12,
    colorScheme: const ColorScheme.light(
      primary: primaryColor,
      primaryContainer: lightPrimaryVariant,
      secondary: accentColor,
      secondaryContainer: lightSecondaryVariant,
      surface: lightSurfaceColor,
      background: lightBackgroundColor,
      error: errorColor,
      onPrimary: Colors.white,
      onSecondary: Colors.black,
      onSurface: lightTextColor,
      onBackground: lightTextColor,
      onError: Colors.white,
      brightness: Brightness.light,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      centerTitle: true,
      elevation: 0,
      iconTheme: const IconThemeData(color: Colors.white),
      titleTextStyle: _headingFont.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: lightSurfaceColor,
      selectedItemColor: primaryColor,
      unselectedItemColor: lightIconColor,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
    ),
    textTheme: _buildLightTextTheme(),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        textStyle: GoogleFonts.montserrat(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryColor,
        side: const BorderSide(color: primaryColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        textStyle: GoogleFonts.montserrat(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accentColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        textStyle: GoogleFonts.montserrat(
          fontWeight: FontWeight.w500,
          fontSize: 16,
        ),
      ),
    ),
    
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Colors.grey[800],
      contentTextStyle: GoogleFonts.montserrat(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    // dialogTheme: DialogTheme(
    //   backgroundColor: lightSurfaceColor,
    //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    //   titleTextStyle: _headingFont.copyWith(
    //     color: lightTextColor,
    //     fontWeight: FontWeight.bold,
    //     fontSize: 20,
    //   ),
    //   contentTextStyle: GoogleFonts.montserrat(
    //     color: lightTextColor,
    //     fontSize: 16,
    //   ),
    // ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: GoogleFonts.montserrat(
        color: lightTextColor.withOpacity(0.7),
      ),
      hintStyle: GoogleFonts.montserrat(color: lightTextColor.withOpacity(0.5)),
    ),
    // For dropdown buttons and other controls
    popupMenuTheme: PopupMenuThemeData(
      color: lightCardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      textStyle: GoogleFonts.montserrat(color: lightTextColor),
    ),
    // tabBarTheme: TabBarTheme(
    //   labelColor: primaryColor,
    //   unselectedLabelColor: lightIconColor,
    //   indicatorSize: TabBarIndicatorSize.label,
    //   indicator: const UnderlineTabIndicator(
    //     borderSide: BorderSide(color: primaryColor, width: 2),
    //   ),
    //   labelStyle: GoogleFonts.montserrat(fontWeight: FontWeight.w600),
    //   unselectedLabelStyle: GoogleFonts.montserrat(),
    // ),
    checkboxTheme: CheckboxThemeData(
      fillColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor;
        }
        return lightIconColor.withOpacity(0.5);
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor;
        }
        return lightIconColor;
      }),
      trackColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor.withOpacity(0.5);
        }
        return lightIconColor.withOpacity(0.3);
      }),
    ),
    radioTheme: RadioThemeData(
      fillColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor;
        }
        return lightIconColor.withOpacity(0.5);
      }),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: primaryColor,
      inactiveTrackColor: lightIconColor.withOpacity(0.3),
      thumbColor: primaryColor,
      overlayColor: primaryColor.withOpacity(0.2),
      valueIndicatorColor: primaryColor,
      valueIndicatorTextStyle: GoogleFonts.montserrat(
        color: Colors.white,
        fontSize: 14,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primaryColor,
      circularTrackColor: lightIconColor,
      linearTrackColor: lightIconColor,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.grey[100],
      disabledColor: Colors.grey[200],
      selectedColor: primaryColor,
      secondarySelectedColor: accentColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      labelStyle: GoogleFonts.montserrat(color: lightTextColor, fontSize: 14),
      secondaryLabelStyle: GoogleFonts.montserrat(
        color: Colors.white,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );

  // Main Theme - Dark Mode
  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: darkBackgroundColor,
    cardColor: darkCardColor,
    shadowColor: Colors.black,
    dividerColor: Colors.white12,
    colorScheme: const ColorScheme.dark(
      primary: primaryColor,
      primaryContainer: darkPrimaryVariant,
      secondary: accentColor,
      secondaryContainer: darkSecondaryVariant,
      surface: darkSurfaceColor,
      background: darkBackgroundColor,
      error: errorColor,
      onPrimary: Colors.white,
      onSecondary: Colors.black,
      onSurface: darkTextColor,
      onBackground: darkTextColor,
      onError: Colors.white,
      brightness: Brightness.dark,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: darkSurfaceColor,
      foregroundColor: darkTextColor,
      centerTitle: true,
      elevation: 0,
      iconTheme: const IconThemeData(color: darkIconColor),
      titleTextStyle: _headingFont.copyWith(
        color: darkTextColor,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: darkSurfaceColor,
      selectedItemColor: primaryColor,
      unselectedItemColor: darkIconColor,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
    ),
    textTheme: _buildDarkTextTheme(),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        textStyle: GoogleFonts.montserrat(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryColor,
        side: const BorderSide(color: primaryColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        textStyle: GoogleFonts.montserrat(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accentColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        textStyle: GoogleFonts.montserrat(
          fontWeight: FontWeight.w500,
          fontSize: 16,
        ),
      ),
    ),
    // cardTheme: CardTheme(
    //   color: darkCardColor,
    //   elevation: 2,
    //   margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
    //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    // ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: darkCardColor,
      contentTextStyle: GoogleFonts.montserrat(color: darkTextColor),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    // dialogTheme: DialogTheme(
    //   backgroundColor: darkSurfaceColor,
    //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    //   titleTextStyle: _headingFont.copyWith(
    //     color: darkTextColor,
    //     fontWeight: FontWeight.bold,
    //     fontSize: 20,
    //   ),
    //   contentTextStyle: GoogleFonts.montserrat(
    //     color: darkTextColor,
    //     fontSize: 16,
    //   ),
    // ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkSurfaceColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: GoogleFonts.montserrat(color: darkTextColor.withOpacity(0.7)),
      hintStyle: GoogleFonts.montserrat(color: darkTextColor.withOpacity(0.5)),
    ),
    // For dropdown buttons and other controls
    popupMenuTheme: PopupMenuThemeData(
      color: darkCardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      textStyle: GoogleFonts.montserrat(color: darkTextColor),
    ),
    // tabBarTheme: TabBarTheme(
    //   labelColor: primaryColor,
    //   unselectedLabelColor: darkIconColor,
    //   indicatorSize: TabBarIndicatorSize.label,
    //   indicator: const UnderlineTabIndicator(
    //     borderSide: BorderSide(color: primaryColor, width: 2),
    //   ),
    //   labelStyle: GoogleFonts.montserrat(fontWeight: FontWeight.w600),
    //   unselectedLabelStyle: GoogleFonts.montserrat(),
    // ),
    checkboxTheme: CheckboxThemeData(
      fillColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor;
        }
        return darkIconColor.withOpacity(0.5);
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor;
        }
        return darkIconColor;
      }),
      trackColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor.withOpacity(0.5);
        }
        return darkIconColor.withOpacity(0.3);
      }),
    ),
    radioTheme: RadioThemeData(
      fillColor: MaterialStateProperty.resolveWith<Color>((states) {
        if (states.contains(MaterialState.selected)) {
          return primaryColor;
        }
        return darkIconColor.withOpacity(0.5);
      }),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: primaryColor,
      inactiveTrackColor: darkIconColor.withOpacity(0.3),
      thumbColor: primaryColor,
      overlayColor: primaryColor.withOpacity(0.2),
      valueIndicatorColor: primaryColor,
      valueIndicatorTextStyle: GoogleFonts.montserrat(
        color: Colors.white,
        fontSize: 14,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primaryColor,
      circularTrackColor: darkIconColor,
      linearTrackColor: darkIconColor,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: darkSurfaceColor,
      disabledColor: darkSurfaceColor.withOpacity(0.5),
      selectedColor: primaryColor,
      secondarySelectedColor: accentColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      labelStyle: GoogleFonts.montserrat(color: darkTextColor, fontSize: 14),
      secondaryLabelStyle: GoogleFonts.montserrat(
        color: Colors.black,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
