import 'package:flutter/material.dart';

import '../router/app_routes.dart';
import '../theme/app_spacing.dart';
import 'current_user_builder.dart';
import 'user_avatar.dart';

/// верхня панель розділів нижньої навігації: заголовок + аватар профілю
/// (ділянки, рослини, календар)
class SectionAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SectionAppBar({super.key, required this.title});

  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      // екрани відкриваються вкладками, тому стрілки «назад» немає
      automaticallyImplyLeading: false,
      title: Text(
        title,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.medium),
          child: CurrentUserBuilder(
            builder: (context, user) => UserAvatar(
              initials: user.initials,
              photoUrl: user.photoUrl,
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
            ),
          ),
        ),
      ],
    );
  }
}
