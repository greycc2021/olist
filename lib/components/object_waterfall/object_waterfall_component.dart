import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:xlist/gen/index.dart';
import 'package:xlist/common/index.dart';
import 'package:xlist/helper/index.dart';
import 'package:xlist/models/index.dart';
import 'package:xlist/constants/index.dart';

/// 瀑布流大图展示: 打开文件夹后图片直接大图展示
class ObjectWaterfallComponent extends StatelessWidget {
  final String path;
  final String tag;
  final String source;
  final UserModel userInfo;
  final List<ObjectModel> objects;
  final bool isShowPreview;

  const ObjectWaterfallComponent({
    Key? key,
    required this.path,
    required this.tag,
    required this.userInfo,
    required this.objects,
    required this.source,
    required this.isShowPreview,
  }) : super(key: key);

  String? _previewUrl(ObjectModel object) {
    if (object.thumb != null && object.thumb!.isNotEmpty) {
      return object.thumb;
    }
    if (PreviewHelper.isImage(object.name ?? '')) {
      return CommonUtils.getDownloadLink(path,
          object: object, userInfo: userInfo);
    }
    return null;
  }

  Widget _buildImage(String url, ObjectModel object) {
    return CachedNetworkImage(
      imageUrl: url,
      cacheKey:
          '$path${object.name}-${object.modified?.millisecondsSinceEpoch}-${object.size}',
      memCacheWidth: 480,
      maxWidthDiskCache: 480,
      maxHeightDiskCache: 960,
      width: double.infinity,
      fit: BoxFit.fitWidth,
      placeholder: (context, url) => Container(
        height: 300.h,
        alignment: Alignment.center,
        child: CupertinoActivityIndicator(),
      ),
      errorWidget: (context, url, error) => Container(
        height: 300.h,
        alignment: Alignment.center,
        child: Assets.common.logo.image(),
      ),
    );
  }

  Widget _buildItem(ObjectModel object) {
    final isDir = object.isDir == true;
    final url = isShowPreview ? _previewUrl(object) : null;

    Widget content;
    if (isDir && isShowPreview) {
      content = FutureBuilder<String?>(
        future:
            FolderCoverHelper.coverUrl('$path${object.name}', userInfo),
        builder: (context, snapshot) {
          if (snapshot.data != null) return _buildImage(snapshot.data!, object);
          return Container(
            height: 300.h,
            alignment: Alignment.center,
            child: Icon(
              FileType.getIcon(object.type ?? 0, object.name ?? ''),
              size: 130.sp,
              color: Get.theme.primaryColor,
            ),
          );
        },
      );
    } else if (url != null) {
      content = _buildImage(url, object);
    } else {
      content = Container(
        height: 300.h,
        alignment: Alignment.center,
        child: Icon(
          FileType.getIcon(object.type ?? 0, object.name ?? ''),
          size: 130.sp,
          color: Get.theme.primaryColor,
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => ObjectHelper.click(
        path: path,
        type: object.type!,
        name: object.name!,
        objects: objects,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: content,
          ),
          SizedBox(height: 8.h),
          Text(
            object.name ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Get.textTheme.bodySmall,
          ),
          SizedBox(height: 20.h),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (objects.isEmpty) {
      return SliverToBoxAdapter(
        child: Column(
          children: [
            SizedBox(height: 350.h),
            Assets.images.empty.image(width: 700.r),
            SizedBox(height: 50.h),
            Text('no_data'.tr, style: Get.textTheme.bodyMedium),
          ],
        ),
      );
    }

    // 懒加载: 按行构建, 只加载可见区域的图片
    final columns = CommonUtils.isPad ? 3 : 2;
    final rowCount = (objects.length + columns - 1) ~/ columns;
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, row) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) SizedBox(width: 16.w),
                Expanded(
                  child: row * columns + c < objects.length
                      ? _buildItem(objects[row * columns + c])
                      : SizedBox(),
                ),
              ],
            ],
          );
        },
        childCount: rowCount,
      ),
    );
  }
}
