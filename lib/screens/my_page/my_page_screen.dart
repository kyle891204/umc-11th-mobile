import 'package:flutter/material.dart';

import '../profile/profile_screen.dart';

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('마이페이지')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            ProfileHeader(),
            SizedBox(height: 16),
            EditProfileButton(),
            SizedBox(height: 32),
            ProfileStats(),
            SizedBox(height: 32),
            FavoriteGenres(),
          ],
        ),
      ),
    );
  }
}
