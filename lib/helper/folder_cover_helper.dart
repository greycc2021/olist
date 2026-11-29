import 'package:xlist/common/index.dart';
import 'package:xlist/models/index.dart';
import 'package:xlist/helper/preview_helper.dart';
import 'package:xlist/repositorys/object_repository.dart';

/// 文件夹封面: 取文件夹内第一张图片作为预览图
class FolderCoverHelper {
  static final Map<String, Future<String?>> _cache = {};

  /// [folderPath] 文件夹完整路径, 如 /personal/001/xxx
  /// [userInfo]   用户信息
  static Future<String?> coverUrl(String folderPath, UserModel userInfo) {
    return _cache.putIfAbsent(folderPath, () => _fetch(folderPath, userInfo));
  }

  static Future<String?> _fetch(String folderPath, UserModel userInfo) async {
    try {
      final response = await ObjectRepository.getList(path: folderPath);
      if (response['code'] != 200) return null;
      final data = FsListModel.fromJson(response['data']);
      for (final item in data.content ?? []) {
        if (item.isDir == true) continue;
        if (!PreviewHelper.isImage(item.name ?? '')) continue;
        if (item.thumb != null && item.thumb!.isNotEmpty) return item.thumb;
        return CommonUtils.getDownloadLink('$folderPath/',
            object: item, userInfo: userInfo);
      }
    } catch (e) {}
    return null;
  }
}
