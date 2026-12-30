import { HttpUtil } from './HttpUtil';

/**
 * 图片资源工具类
 * 根据商品ID获取对应的本地图片资源
 * 支持网络图片加载
 */

// 商品ID到图片资源的映射
function getProductImageResource(productId: number): ResourceStr {
  // 根据商品ID返回对应的图片资源
  // 如果图片不存在，返回默认占位图
  console.info(`[ImageUtil] 获取商品图片，ID: ${productId}`);
  switch (productId) {
    // 应季新品
    case 101:
      return $r('app.media.product101');
    case 102:
      return $r('app.media.product102');
    case 103:
      return $r('app.media.product103');
    // 吾家必喝
    case 201:
      return $r('app.media.product201');
    case 202:
      return $r('app.media.product202');
    case 203:
      return $r('app.media.product203');
    // 经典奶茶
    case 301:
      return $r('app.media.product301');
    case 302:
      return $r('app.media.product302');
    case 303:
      return $r('app.media.product303');
    case 304:
      return $r('app.media.product304');
    // 小零食
    case 401:
      return $r('app.media.product401');
    case 402:
      return $r('app.media.product402');
    case 403:
      return $r('app.media.product403');
    case 404:
      return $r('app.media.product404');
    // 鲜香果茶
    case 501:
      return $r('app.media.product501');
    case 502:
      return $r('app.media.product502');
    case 503:
      return $r('app.media.product503');
    case 504:
      return $r('app.media.product504');
    case 505:
      return $r('app.media.product505');
    default:
      // 默认返回占位图
      console.warn(`[ImageUtil] 未找到商品ID ${productId} 对应的图片，使用默认占位图`);
      return $r('app.media.startIcon');
  }
}

export class ImageUtil {
  /**
   * 根据商品ID获取图片资源
   * @param productId 商品ID
   * @returns 图片资源
   */
  static getProductImage(productId: number): ResourceStr {
    return getProductImageResource(productId);
  }

  /**
   * 根据图片名称获取资源（如果图片名称是字符串格式）
   * @param imageName 图片名称，如 "product101.png"
   * @returns 图片资源
   */
  static getImageByName(imageName: string): ResourceStr {
    if (!imageName || imageName === '') {
      console.warn('[ImageUtil] 图片名称为空，使用默认占位图');
      return $r('app.media.startIcon');
    }

    console.info(`[ImageUtil] 根据图片名称获取资源: ${imageName}`);

    // 提取商品ID（从 "product101.png" 中提取 101）
    const match = imageName.match(/product(\d+)\.png/);
    if (match && match[1]) {
      const productId = parseInt(match[1]);
      console.info(`[ImageUtil] 从图片名称解析出商品ID: ${productId}`);
      return getProductImageResource(productId);
    }

    // 如果无法解析，返回默认图片
    console.warn(`[ImageUtil] 无法从图片名称 "${imageName}" 解析商品ID，使用默认占位图`);
    return $r('app.media.startIcon');
  }

  /**
   * 获取加载/空状态图片
   * @returns 加载图片资源
   */
  static getLoadingImage(): ResourceStr {
    return $r('app.media.loading');
  }

  /**
   * 判断是否是网络图片URL
   * @param imagePath 图片路径
   * @returns 是否是网络图片
   */
  static isNetworkImage(imagePath: string): boolean {
    return imagePath.startsWith('http') || imagePath.startsWith('/images/');
  }

  /**
   * 构建完整的网络图片URL
   * @param imagePath 图片路径（相对或绝对）
   * @returns 完整的网络图片URL
   */
  static buildImageUrl(imagePath: string): string {
    if (imagePath.startsWith('http')) {
      return imagePath;
    }
    if (imagePath.startsWith('/images/')) {
      return `${HttpUtil.getServerBaseUrl()}${imagePath}`;
    }
    // 如果不是网络路径，返回原路径
    return imagePath;
  }
}

