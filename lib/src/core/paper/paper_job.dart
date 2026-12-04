// Runs one paper job (print, share, render) at a time, so a double tap cannot open two print dialogs or share
// sheets while a sheet is still being prepared. The state says whether a job is running.

import 'package:flutter_riverpod/flutter_riverpod.dart';

class PaperJobController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> run(Future<void> Function() job) async {
    if (state) return;
    state = true;
    try {
      await job();
    } finally {
      state = false;
    }
  }
}

final paperJobProvider = NotifierProvider<PaperJobController, bool>(PaperJobController.new);
