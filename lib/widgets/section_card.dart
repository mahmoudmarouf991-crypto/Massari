import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

/// بطاقة قسم بعنوان وأيقونة (زي كروت الموقع)
class SectionCard extends StatelessWidget {
  final String icon;
  final String title;
  final String? subtitle;
  final Widget child;

  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(icon, style: TextStyle(fontSize: 15)),
              ),
              SizedBox(width: 9),
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.ink)),
              if (subtitle != null) ...[
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    subtitle!,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
