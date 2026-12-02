import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class LiloCard extends StatelessWidget {
  const LiloCard(
      {super.key,
      required this.child,
      this.color,
      this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext c) => Container(
      padding: padding,
      decoration: BoxDecoration(
          color: color ?? Theme.of(c).cardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .035),
                blurRadius: 18,
                offset: const Offset(0, 7))
          ]),
      child: child);
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext c) => Row(children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.4))),
        if (action != null)
          TextButton(
              onPressed: onAction,
              child: Text(action!,
                  style: const TextStyle(
                      color: AppColors.purpleDark,
                      fontWeight: FontWeight.w700)))
      ]);
}

class LiloAvatar extends StatelessWidget {
  const LiloAvatar({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext c) => Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient:
              LinearGradient(colors: [Color(0xFFFFD7C2), Color(0xFFF29B88)])),
      child: Center(child: Text('🐻', style: TextStyle(fontSize: size * .56))));
}

class TinyTag extends StatelessWidget {
  const TinyTag(this.label,
      {super.key,
      this.color = AppColors.mint,
      this.textColor = AppColors.green});
  final String label;
  final Color color, textColor;
  @override
  Widget build(BuildContext c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
      child: Text(label,
          style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: .4)));
}
