import 'package:flutter/material.dart';
import '../utils/responsive_utils.dart';

/// A wrapper widget that makes its child responsive based on screen size
class ResponsiveWrapper extends StatelessWidget {
  final Widget child;
  final bool preventScrolling;
  
  /// Creates a responsive wrapper that scales its child based on screen size
  /// 
  /// The [child] is the widget to wrap with responsive scaling
  /// [preventScrolling] determines if scrolling should be prevented
  const ResponsiveWrapper({
    Key? key, 
    required this.child,
    this.preventScrolling = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (preventScrolling) {
      return _buildResponsiveChild(context);
    }
    
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: _buildResponsiveChild(context),
    );
  }

  Widget _buildResponsiveChild(BuildContext context) {
    // Use LayoutBuilder to get constraints
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          width: constraints.maxWidth,
          constraints: BoxConstraints(
            minHeight: preventScrolling ? constraints.maxHeight : 0,
          ),
          child: child,
        );
      },
    );
  }
}

/// A responsive screen widget that provides proper padding and handles screen overflow
class ResponsiveScreen extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool scrollable;
  final Color? backgroundColor;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final PreferredSizeWidget? appBar;
  final Widget? drawer;
  final Widget? endDrawer;
  final bool extendBodyBehindAppBar;
  
  /// Creates a responsive screen that adapts to different device sizes
  const ResponsiveScreen({
    Key? key,
    required this.child,
    this.padding,
    this.scrollable = true,
    this.backgroundColor,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.appBar,
    this.drawer,
    this.endDrawer,
    this.extendBodyBehindAppBar = false,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    Widget content = child;
    
    // Apply padding if provided
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    
    // Apply scrolling if needed
    if (scrollable) {
      content = SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: content,
      );
    }
    
    return Scaffold(
      backgroundColor: backgroundColor,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      appBar: appBar,
      drawer: drawer,
      endDrawer: endDrawer,
      body: content,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      // Enable resizeToAvoidBottomInset to prevent keyboard overflow issues
      resizeToAvoidBottomInset: true,
    );
  }
}

/// A responsive container that adapts its size based on screen dimensions
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final AlignmentGeometry? alignment;
  final BoxDecoration? decoration;
  final BoxConstraints? constraints;
  final bool applyWidthScale;
  final bool applyHeightScale;
  
  /// Creates a responsive container that scales with the screen size
  const ResponsiveContainer({
    Key? key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.decoration,
    this.constraints,
    this.applyWidthScale = true,
    this.applyHeightScale = true,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width != null && applyWidthScale 
          ? ResponsiveUtils.getResponsiveWidth(context, width!)
          : width,
      height: height != null && applyHeightScale
          ? ResponsiveUtils.getResponsiveHeight(context, height!)
          : height,
      padding: padding,
      margin: margin,
      alignment: alignment,
      decoration: decoration,
      constraints: constraints,
      child: child,
    );
  }
}

/// A responsive text widget that scales font size based on screen dimensions
class ResponsiveText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;
  final bool softWrap;
  final double? scaleFactor;
  
  /// Creates a responsive text widget that scales based on screen dimensions
  const ResponsiveText(
    this.text, {
    Key? key,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap = true,
    this.scaleFactor,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    TextStyle? effectiveStyle = style;
    if (effectiveStyle != null && effectiveStyle.fontSize != null) {
      double fontSize = scaleFactor != null
          ? ResponsiveUtils.getResponsiveFontSize(context, effectiveStyle.fontSize! * scaleFactor!)
          : ResponsiveUtils.getResponsiveFontSize(context, effectiveStyle.fontSize!);
      
      effectiveStyle = effectiveStyle.copyWith(fontSize: fontSize);
    }
    
    return Text(
      text,
      style: effectiveStyle,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
    );
  }
}

/// A responsive sized box that scales with the screen dimensions
class ResponsiveSizedBox extends StatelessWidget {
  final double? width;
  final double? height;
  final Widget? child;
  
  /// Creates a responsive sized box that scales with screen dimensions
  const ResponsiveSizedBox({
    Key? key,
    this.width,
    this.height,
    this.child,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width != null 
          ? ResponsiveUtils.getResponsiveWidth(context, width!)
          : null,
      height: height != null
          ? ResponsiveUtils.getResponsiveHeight(context, height!)
          : null,
      child: child,
    );
  }
}
