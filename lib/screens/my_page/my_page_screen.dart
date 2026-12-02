import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/models/member_info.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/auth_view_model.dart';
import '../../widgets/movielog_button.dart';
import '../about/about_screen.dart';
import '../profile/profile_screen.dart';

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('로그아웃할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
    // 상태가 signedOut이 되면 Router가 /login으로 보냅니다.
    if (confirmed == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final member = auth.member;

    return Scaffold(
      appBar: AppBar(
        title: const Text('마이페이지'),
        actions: [
          IconButton(
            tooltip: '앱 정보',
            color: AppColors.violet,
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.push(AboutScreen.routePath),
          ),
          TextButton(
            onPressed: () => _confirmLogout(context),
            child: const Text('로그아웃'),
          ),
        ],
      ),
      body: switch ((member, auth.memberStatus)) {
        (null, MemberLoadStatus.error) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('내 정보를 불러오지 못했어요.'),
              const SizedBox(height: 12),
              MovieLogButton(
                label: '다시 시도',
                onPressed: () => auth.loadMember(force: true),
              ),
            ],
          ),
        ),
        (null, _) => const Center(child: CircularProgressIndicator()),
        (final MemberInfo member, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _MemberHeader(member: member),
              const SizedBox(height: 16),
              MovieLogButton(
                label: '프로필 수정',
                width: 120,
                onPressed: () => context.push('/my/profile/edit'),
              ),
              const SizedBox(height: 32),
              const ProfileStats(),
              const SizedBox(height: 24),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.star_outline_rounded),
                  title: const Text('내가 등록한 평점'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/my/ratings'),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: const Text('내 즐겨찾기'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/my/favorites'),
                ),
              ),
              const SizedBox(height: 32),
              const FavoriteGenres(),
            ],
          ),
        ),
      },
    );
  }
}

class _MemberHeader extends StatelessWidget {
  const _MemberHeader({required this.member});

  final MemberInfo member;

  static String _joinedAt(DateTime date) {
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${two(local.month)}.${two(local.day)} 가입';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const CircleAvatar(
          radius: 44,
          backgroundImage: AssetImage(
            'assets/images/profile/profile_movielog.jpg',
          ),
        ),
        const SizedBox(height: 12),
        Text(member.nickname, style: AppTextStyles.titleMedium),
        const SizedBox(height: 4),
        Text(member.email, style: AppTextStyles.bodySmall),
        const SizedBox(height: 2),
        Text(
          _joinedAt(member.createdAt),
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.violet),
        ),
      ],
    );
  }
}
