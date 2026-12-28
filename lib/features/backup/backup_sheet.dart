import 'dart:convert';
import 'package:flutter/material.dart';
import '../../app/diary_controller.dart';
import '../../core/values.dart';
import '../../data/backup.dart';
import '../../shared/components.dart';
import '../../shared/truck_art.dart';
import 'diary_files.dart';

/// Save, send or restore a copy of the whole diary.
Future<void> showBackupSheet(
  BuildContext context, {
  required DiaryController diary,
  required DiaryFiles files,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _BackupSheet(diary: diary, files: files),
);

class _BackupSheet extends StatefulWidget {
  const _BackupSheet({required this.diary, required this.files});
  final DiaryController diary;
  final DiaryFiles files;
  @override
  State<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<_BackupSheet> {
  bool busy = false;
  String? message;

  String get _name => 'doodh-hisab-${dateKey(DateTime.now())}.json';

  Future<void> _run(Future<String?> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    String? result;
    try {
      result = await action();
    } on FormatException {
      result = Words.badBackup;
    } catch (_) {
      result = Words.fileError;
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      message = result;
    });
  }

  Future<String?> _save() async {
    final text = await widget.diary.exportBackup();
    return await widget.files.save(_name, text) ? Words.backupSaved : null;
  }

  Future<String?> _send() async {
    final text = await widget.diary.exportBackup();
    await widget.files.share(_name, utf8.encode(text), 'application/json');
    return null;
  }

  Future<String?> _restore() async {
    final text = await widget.files.open();
    if (text == null) return null;
    final backup = Backup.decode(text);
    if (!mounted) return null;
    final confirmed = await confirmSheet(
      context,
      title: Words.restoreConfirm,
      summary: Text(
        'The file has ${backup.milk.length} days and '
        '${backup.settlements.length} paid Hisab. Everything now on this '
        'phone (${widget.diary.entries.length} days, '
        '${widget.diary.settlements.length} Hisab) will be replaced.',
        textAlign: TextAlign.center,
      ),
      action: Words.restore,
    );
    if (!confirmed) return null;
    return await widget.diary.importBackup(backup)
        ? Words.restored
        : Words.fileError;
  }

  Widget _button(String key, String label, Color color, VoidCallback onTap) {
    final [urdu, english] = label.split('\n');
    final ink = color == TruckColors.pink ? Colors.white : TruckColors.teal;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Pressable(
        enabled: !busy,
        child: FilledButton(
          key: ValueKey(key),
          style: FilledButton.styleFrom(
            backgroundColor: color,
            minimumSize: const Size.fromHeight(64),
          ),
          onPressed: busy ? null : onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                urdu,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: nastaliq(16, color: ink),
              ),
              Text(
                english,
                textAlign: TextAlign.center,
                style: baloo(14, color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BilingualText(
            Words.backupTitle,
            centered: true,
            urduSize: 20,
            englishSize: 16,
            bold: true,
          ),
          _button(
            'backup-save',
            Words.backupSave,
            TruckColors.pink,
            () => _run(_save),
          ),
          _button(
            'backup-send',
            Words.backupSend,
            TruckColors.aqua,
            () => _run(_send),
          ),
          _button(
            'backup-restore',
            Words.restore,
            TruckColors.gold,
            () => _run(_restore),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: BilingualText(
                message ?? Words.offline,
                centered: true,
                urduSize: 15,
                bold: message != null,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
