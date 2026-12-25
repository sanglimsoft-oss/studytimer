import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studytimer_core/studytimer_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../../core/strings.dart';
import '../../state/app_controller.dart';
import 'number_tile.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appProvider).settings;
    final controller = ref.read(appProvider.notifier);
    final name = context.t(AppInfo.nameEn, AppInfo.nameKo);
    final minutes = context.minutes;
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.t('Settings', '설정'))),
      body: SafeArea(
        child: ListView(
          children: [
            header(context.t('Goal', '목표')),
            NumberTile(
              title: context.t('Daily goal (min)', '일일 목표(분)'),
              value: settings.goalMinutes,
              max: 1440,
              step: 15,
              label: (v) => v == 0 ? context.t('Off', '끔') : minutes(v),
              onChanged: (v) =>
                  controller.updateSettings(settings.copyWith(goalMinutes: v)),
            ),
            header(context.t('Countdown', '내림 타이머')),
            NumberTile(
              title: context.t('Length (min)', '길이(분)'),
              value: settings.countdownMinutes,
              min: 1,
              max: 720,
              step: 5,
              label: minutes,
              onChanged: (v) => controller.updateSettings(
                settings.copyWith(countdownMinutes: v),
              ),
            ),
            header(context.t('Focus / break intervals', '집중/휴식 간격')),
            NumberTile(
              title: context.t('Focus (min)', '집중(분)'),
              value: settings.focusMinutes,
              min: 1,
              max: 240,
              step: 5,
              label: minutes,
              onChanged: (v) =>
                  controller.updateSettings(settings.copyWith(focusMinutes: v)),
            ),
            NumberTile(
              title: context.t('Break (min)', '휴식(분)'),
              value: settings.shortBreakMinutes,
              min: 1,
              max: 120,
              label: minutes,
              onChanged: (v) => controller.updateSettings(
                settings.copyWith(shortBreakMinutes: v),
              ),
            ),
            NumberTile(
              title: context.t('Long break every (rounds)', '긴 휴식 주기(회)'),
              value: settings.longBreakEvery,
              max: 12,
              label: (v) => v == 0 ? context.t('Off', '끔') : '$v',
              onChanged: (v) => controller.updateSettings(
                settings.copyWith(longBreakEvery: v),
              ),
            ),
            if (settings.longBreakEvery > 0)
              NumberTile(
                title: context.t('Long break (min)', '긴 휴식(분)'),
                value: settings.longBreakMinutes,
                min: 1,
                max: 120,
                step: 5,
                label: minutes,
                onChanged: (v) => controller.updateSettings(
                  settings.copyWith(longBreakMinutes: v),
                ),
              ),
            NumberTile(
              title: context.t('Rounds', '반복 횟수'),
              value: settings.rounds,
              max: 24,
              label: (v) => v == 0 ? context.t('No limit', '제한 없음') : '$v',
              onChanged: (v) =>
                  controller.updateSettings(settings.copyWith(rounds: v)),
            ),
            header(context.t('Notifications', '알림')),
            SwitchListTile(
              title: Text(context.t('Timer end alerts', '타이머 종료 알림')),
              subtitle: Text(
                context.t(
                  'Power saving can delay alerts by a few minutes.',
                  '절전 상태에서는 알림이 몇 분 늦을 수 있습니다.',
                ),
              ),
              value: settings.alerts,
              onChanged: (on) async {
                final messenger = ScaffoldMessenger.of(context);
                final denied = context.t(
                  'Allow notifications in the system settings.',
                  '시스템 설정에서 알림을 허용해 주세요.',
                );
                if (!await controller.setAlerts(on)) {
                  messenger.showSnackBar(SnackBar(content: Text(denied)));
                }
              },
            ),
            header(context.t('Data', '데이터')),
            Builder(
              builder: (tile) => ListTile(
                leading: const Icon(Icons.ios_share),
                title: Text(context.t('Export records (CSV)', '기록 CSV 내보내기')),
                onTap: () => _export(tile, ref),
              ),
            ),
            header(context.t('About', '정보')),
            ListTile(
              title: Text(context.t('Source code', '소스 코드')),
              subtitle: const Text(AppInfo.sourceUrl),
              onTap: () => _open(context, Uri.parse(AppInfo.sourceUrl)),
            ),
            ListTile(
              title: Text(context.t('More open-source apps', '다른 오픈소스 앱')),
              subtitle: const Text(AppInfo.organizationUrl),
              onTap: () => _open(context, Uri.parse(AppInfo.organizationUrl)),
            ),
            ListTile(
              title: Text(context.t('Contact', '문의')),
              subtitle: const Text(AppInfo.supportEmail),
              onTap: () => _open(
                context,
                Uri(
                  scheme: 'mailto',
                  path: AppInfo.supportEmail,
                  query: 'subject=${Uri.encodeComponent(name)}',
                ),
              ),
            ),
            ListTile(
              title: Text(context.t('Open-source licenses', '오픈소스 라이선스')),
              onTap: () =>
                  showLicensePage(context: context, applicationName: name),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final data = ref.read(appProvider);
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    if (data.log.sessions.isEmpty) {
      say(context.t('No records to export.', '내보낼 기록이 없습니다.'));
      return;
    }
    final failed = context.t('Export failed.', '내보내지 못했습니다.');
    // iPad anchors the share sheet to the tapped row.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final csv = sessionsToCsv(
      data.log.sessions,
      subjects: data.subjects,
      byteOrderMark: true,
    );
    try {
      await ref.read(shareCsvProvider)(csv, origin);
    } on Object {
      say(failed);
    }
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.t('Could not open it.', '열 수 없습니다.');
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      opened = false;
    }
    if (!opened) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }
}
