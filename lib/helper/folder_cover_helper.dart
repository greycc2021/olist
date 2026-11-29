import 'dart:async';

import 'package:get_storage/get_storage.dart';

import 'package:xlist/common/index.dart';
import 'package:xlist/models/index.dart';
import 'package:xlist/helper/preview_helper.dart';
import 'package:xlist/repositorys/object_repository.dart';

/// 文件夹封面: 取文件夹内第一张图片作为预览图
class FolderCoverHelper {
  static final Map<String, Future<String?>> _cache = {};

  // 限制并发, 避免一屏几十个封面请求挤爆服务器
  static int _running = 0;
  static final List<Future<void> Function()> _queue = [];

  static Future<String?> _limited(Future<String?> Function() task) async {
    if (_running >= 4) {
      final done = Completer<void>();
      _queue.add(() async => done.complete());
      await done.future;
    }
    _running++;
    try {
      return await task();
    } finally {
      _running--;
      if (_queue.isNotEmpty) {
        final next = _queue.removeAt(0);
        next();
      }
    }
  }

  /// [folderPath] 文件夹完整路径, 如 /personal/001/xxx
  /// [userInfo]   用户信息
  static Future<String?> coverUrl(String folderPath, UserModel userInfo) {
    return _cache.putIfAbsent(
        folderPath, () => _limited(() => _fetch(folderPath, userInfo)));
  }

  static final _box = GetStorage('CoverCache');
  static bool _boxReady = false;

  static Future<String?> _fetch(String folderPath, UserModel userInfo) async {
    try {
      if (!_boxReady) {
        await GetStorage.init('CoverCache');
        _boxReady = true;
      }
      final cached = _box.read<String>(folderPath);
      if (cached != null && cached.isNotEmpty) return cached;

      final response = await ObjectRepository.getList(path: folderPath);
      if (response['code'] != 200) return null;
      final data = FsListModel.fromJson(response['data']);
      for (final item in data.content ?? []) {
        if (item.isDir == true) continue;
        if (!PreviewHelper.isImage(item.name ?? '')) continue;
        final url = (item.thumb != null && item.thumb!.isNotEmpty)
            ? item.thumb
            : CommonUtils.getDownloadLink('$folderPath/',
                object: item, userInfo: userInfo);
        if (url != null) _box.write(folderPath, url);
        return url;
      }
    } catch (e) {}
    return null;
  }
}
