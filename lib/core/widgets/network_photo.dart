import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// фото з хмарного сховища з локальним кешем (FR-11):
/// без мережі показується збережена копія, а якщо її нема — заглушка
class NetworkPhoto extends StatelessWidget {
  const NetworkPhoto({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.borderRadius = 0,
    this.placeholderIcon = Icons.image_outlined,
  });

  final String? url;
  final double? width;
  final double? height;
  final double borderRadius;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: AppColors.primaryLight,
      alignment: Alignment.center,
      child: Icon(placeholderIcon, color: AppColors.primaryDark),
    );
    final photoUrl = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: (photoUrl == null || photoUrl.isEmpty)
          ? placeholder
          : CachedNetworkImage(
              imageUrl: photoUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(
                width: width,
                height: height,
                color: AppColors.primaryLight,
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (_, _, _) => placeholder,
            ),
    );
  }
}
