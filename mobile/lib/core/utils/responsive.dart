import 'package:flutter/material.dart';

enum DeviceType { mobile, tablet, desktop }

class Responsive {
  static DeviceType deviceType(double width) {
    if (width >= 1024) return DeviceType.desktop;
    if (width >= 640) return DeviceType.tablet;
    return DeviceType.mobile;
  }

  static bool isCompactPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 430;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 640;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= 640 && w < 1024;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1024;

  static double pageHorizontalPadding(double width) {
    if (width >= 1200) return 40;
    if (width >= 640) return 24;
    return 14;
  }

  static int productGridColumns(double width) {
    if (width >= 1000) return 4;
    if (width >= 640) return 3;
    return 2;
  }

  static double productCardAspectRatio(double width) {
    if (width < 400) return 0.64;
    if (width < 640) return 0.69;
    return 0.72;
  }
}

/// Renders children in a horizontal Row when [width] >= [breakpoint],
/// or stacks them cleanly in a Column with vertical spacing on smaller screens.
class ResponsiveRowOrColumn extends StatelessWidget {
  final double breakpoint;
  final double spacing;
  final List<Widget> children;
  final List<int>? flexes;
  final CrossAxisAlignment columnCrossAxisAlignment;

  const ResponsiveRowOrColumn({
    super.key,
    this.breakpoint = 560,
    this.spacing = 12,
    required this.children,
    this.flexes,
    this.columnCrossAxisAlignment = CrossAxisAlignment.stretch,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          final rowChildren = <Widget>[];
          for (var i = 0; i < children.length; i++) {
            final flex = (flexes != null && i < flexes!.length) ? flexes![i] : 1;
            rowChildren.add(Expanded(flex: flex, child: children[i]));
            if (i < children.length - 1) {
              rowChildren.add(SizedBox(width: spacing));
            }
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rowChildren,
          );
        }

        final colChildren = <Widget>[];
        for (var i = 0; i < children.length; i++) {
          colChildren.add(children[i]);
          if (i < children.length - 1) {
            colChildren.add(SizedBox(height: spacing));
          }
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: columnCrossAxisAlignment,
          children: colChildren,
        );
      },
    );
  }
}
