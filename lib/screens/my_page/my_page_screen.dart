import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/movielog_button.dart';
import '../profile/profile_screen.dart';

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('마이페이지')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const ProfileHeader(),
            const SizedBox(height: 16),
            // 고정 너비 버튼 예시
            MovieLogButton(label: '프로필 수정', width: 120, onPressed: () {}),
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
            const SizedBox(height: 32),
            const FavoriteGenres(),
          ],
        ),
      ),
    );
  }
}
