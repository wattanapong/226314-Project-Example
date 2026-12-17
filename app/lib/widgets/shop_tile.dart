import 'package:flutter/material.dart';

import '../models/shop.dart';
import 'common.dart';

/// การ์ดร้านในหน้ารายการ
class ShopTile extends StatelessWidget {
  const ShopTile({super.key, required this.shop, this.onTap, this.trailing});
  final Shop shop;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryAvatar(shop.category, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shop.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(shop.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                    if (shop.programs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.loyalty, size: 16, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(shop.programs.first.ruleText,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelMedium),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
