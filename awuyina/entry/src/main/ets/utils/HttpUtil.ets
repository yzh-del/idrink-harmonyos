import http from '@ohos.net.http';

// ==============================================
// ⚠️⚠️⚠️ 请务必修改此处的 IP 地址 ⚠️⚠️⚠️
// 1. 电脑和手机/模拟器必须在同一 WiFi 下
// 2. Windows 运行 ipconfig，Mac 运行 ifconfig 查看本机 IP
// 3. 不要是 127.0.0.1，要是 192.168.x.x 这种
// ==============================================
const SERVER_IP = "192.168.1.100"; // <--- 示例 IP：请修改为你电脑的局域网 IP（ipconfig 查看）
const PORT = "3000";
const BASE_URL = `http://${SERVER_IP}:${PORT}/api`;
const SERVER_BASE_URL = `http://${SERVER_IP}:${PORT}`;

export class HttpUtil {
  /**
   * 获取服务器基础URL（用于构建图片等静态资源URL）
   */
  static getServerBaseUrl(): string {
    return SERVER_BASE_URL;
  }
  static async get(url: string) {
    let httpRequest = http.createHttp();
    try {
      // 增加打印，方便调试 URL 是否正确
      console.info(`[HttpUtil] GET requesting: ${BASE_URL + url}`);

      let result = await httpRequest.request(BASE_URL + url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.OBJECT,
        connectTimeout: 5000, // 5秒超时
        readTimeout: 5000
      });

      console.info(`[HttpUtil] GET Success: ${result.responseCode}`);
      return result.result;
    } catch (err) {
      console.error('[HttpUtil] GET Error:', JSON.stringify(err));
      return null;
    } finally {
      httpRequest.destroy();
    }
  }

  static async post(url: string, data: Object) {
    let httpRequest = http.createHttp();
    try {
      console.info(`[HttpUtil] POST requesting: ${BASE_URL + url}`);
      console.info(`[HttpUtil] POST Data: ${JSON.stringify(data)}`);

      let result = await httpRequest.request(BASE_URL + url, {
        method: http.RequestMethod.POST,
        // 显式指定 Header
        header: {
          'Content-Type': 'application/json'
        },
        // 确保数据被序列化
        extraData: data,
        expectDataType: http.HttpDataType.OBJECT,
        connectTimeout: 8000, // 增加超时时间
        readTimeout: 8000
      });

      console.info(`[HttpUtil] POST Success: ${result.responseCode}`);
      
      // 验证返回结果格式
      if (!result || !result.result) {
        console.warn('[HttpUtil] POST 返回结果为空');
        return null;
      }
      
      // 确保返回的是对象类型
      const responseData = result.result;
      if (typeof responseData !== 'object' || Array.isArray(responseData)) {
        console.warn('[HttpUtil] POST 返回结果格式不正确:', typeof responseData);
        return null;
      }
      
      // 检查HTTP状态码，非2xx状态码也返回结果（让调用方处理业务逻辑）
      if (result.responseCode >= 200 && result.responseCode < 300) {
        return responseData;
      } else {
        console.warn(`[HttpUtil] POST 非成功状态码: ${result.responseCode}`);
        // 即使状态码不是2xx，也返回结果，让调用方判断
        return responseData;
      }
    } catch (err) {
      const errStr = JSON.stringify(err);
      console.error('[HttpUtil] POST Error:', errStr);
      console.error('[HttpUtil] 请求URL:', BASE_URL + url);
      console.error('[HttpUtil] 请求数据:', JSON.stringify(data));
      
      // 常见错误处理
      if (errStr.includes("202") || errStr.includes("28")) {
        console.error("[HttpUtil] 可能是网络权限问题，请检查 module.json5 是否配置了 ohos.permission.INTERNET");
      } else if (errStr.includes("timeout") || errStr.includes("超时")) {
        console.error("[HttpUtil] 请求超时，请检查：");
        console.error("  1. 后端服务器是否运行");
        console.error("  2. IP地址是否正确（当前: " + SERVER_IP + "）");
        console.error("  3. 手机/模拟器与电脑是否在同一WiFi");
      } else if (errStr.includes("ECONNREFUSED") || errStr.includes("连接被拒绝")) {
        console.error("[HttpUtil] 连接被拒绝，后端服务器可能未启动");
        console.error("  请运行: cd idrink-server-sql && node server.js");
      }
      return null;
    } finally {
      try {
        httpRequest.destroy();
      } catch (destroyError) {
        console.warn('[HttpUtil] 销毁请求对象失败:', JSON.stringify(destroyError));
      }
    }
  }

  static async put(url: string, data: Object) {
    let httpRequest = http.createHttp();
    try {
      console.info(`[HttpUtil] PUT requesting: ${BASE_URL + url}`);
      console.info(`[HttpUtil] PUT Data: ${JSON.stringify(data)}`);

      let result = await httpRequest.request(BASE_URL + url, {
        method: http.RequestMethod.PUT,
        header: {
          'Content-Type': 'application/json'
        },
        extraData: data,
        expectDataType: http.HttpDataType.OBJECT,
        connectTimeout: 8000,
        readTimeout: 8000
      });

      console.info(`[HttpUtil] PUT Success: ${result.responseCode}`);
      
      if (!result || !result.result) {
        console.warn('[HttpUtil] PUT 返回结果为空');
        return null;
      }
      
      const responseData = result.result;
      if (typeof responseData !== 'object' || Array.isArray(responseData)) {
        console.warn('[HttpUtil] PUT 返回结果格式不正确:', typeof responseData);
        return null;
      }
      
      if (result.responseCode >= 200 && result.responseCode < 300) {
        return responseData;
      } else {
        console.warn(`[HttpUtil] PUT 非成功状态码: ${result.responseCode}`);
        return responseData;
      }
    } catch (err) {
      const errStr = JSON.stringify(err);
      console.error('[HttpUtil] PUT Error:', errStr);
      console.error('[HttpUtil] 请求URL:', BASE_URL + url);
      console.error('[HttpUtil] 请求数据:', JSON.stringify(data));
      return null;
    } finally {
      try {
        httpRequest.destroy();
      } catch (destroyError) {
        console.warn('[HttpUtil] 销毁请求对象失败:', JSON.stringify(destroyError));
      }
    }
  }
}