import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/about_view_model.dart';

/// 앱 정보와 TMDB 출처 표기. TMDB가 MovieLog를 보증하는 것처럼 보이지 않게 안내 문구를 그대로 씁니다.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const routePath = '/my/about';
  static const tmdbNotice =
      'This product uses the TMDB API but is not endorsed or certified by TMDB.';

  @override
  Widget build(BuildContext context) {
    final versionLabel = context.watch<AboutViewModel>().versionLabel;

    return Scaffold(
      appBar: AppBar(title: const Text('앱 정보'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 32),
          Center(
            child: Image.asset('assets/logos/movielog_logo.png', width: 84),
          ),
          const SizedBox(height: 24),
          const Text(
            'MovieLog',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            '버전 $versionLabel',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 36),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.gray.withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '영화 정보 · TMDB',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.violet,
                  ),
                ),
                const SizedBox(height: 12),
                // 공식 로고의 색상·비율·방향은 바꾸지 않습니다.
                SvgPicture.asset(
                  'assets/logos/tmdb_logo.svg',
                  width: 160,
                  semanticsLabel: 'TMDB',
                ),
                const SizedBox(height: 16),
                const Text(tmdbNotice, style: AppTextStyles.bodyMedium),
                const SizedBox(height: 8),
                const SelectableText(
                  'https://www.themoviedb.org',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text('오픈소스 라이선스', style: AppTextStyles.titleMedium),
          const SizedBox(height: 12),
          const Text(
            'Manrope · Material Icons',
            style: AppTextStyles.bodyMedium,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'MovieLog',
                applicationVersion: versionLabel,
              ),
              child: const Text('Flutter/패키지 라이선스 보기'),
            ),
          ),
        ],
      ),
    );
  }
}
