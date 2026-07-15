/** yuanzhe.tech 远程服务客户端。Session cookie 仅保存在当前应用进程。 */
import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

export interface HttpResult {
  status: number;
  body: string;
  cookies: string;
}

export class Http {
  static readonly BASE: string = 'http://yuanzhe.tech';
  private static readonly TIMEOUT: number = 12000;
  private static readonly HEALTH_TIMEOUT: number = 3000;
  private static sessionCookie: string = '';
  private static offlineMode: boolean = false;

  static hasSession(): boolean { return Http.sessionCookie.length > 0; }
  static isOfflineMode(): boolean { return Http.offlineMode; }

  static setOfflineMode(offline: boolean): void {
    Http.offlineMode = offline;
    AppStorage.setOrCreate<boolean>('isOfflineMode', offline);
  }

  static clearSession(updateLoginState: boolean = true): void {
    Http.sessionCookie = '';
    if (updateLoginState) AppStorage.setOrCreate<boolean>('isAuthenticated', false);
  }

  private static captureCookie(cookies: string): void {
    if (!cookies) return;
    const first = cookies.split(';')[0].trim();
    if (first.includes('=')) Http.sessionCookie = first;
  }

  private static async request(path: string, method: http.RequestMethod, body?: object,
    invalidateOn401: boolean = false, timeout: number = Http.TIMEOUT): Promise<HttpResult> {
    const empty: HttpResult = { status: 0, body: '', cookies: '' };
    if (Http.offlineMode && path !== '/api/health') return empty;
    const headers: Record<string, string> = { 'Content-Type': 'application/json' };
    if (Http.sessionCookie) headers.Cookie = Http.sessionCookie;
    const options: http.HttpRequestOptions = {
      method,
      connectTimeout: timeout,
      readTimeout: timeout,
      header: headers
    };
    if (body !== undefined) options.extraData = JSON.stringify(body);

    const httpInst = http.createHttp();
    try {
      const response = await httpInst.request(Http.BASE + path, options);
      const value = response.result;
      const result: HttpResult = {
        status: Number(response.responseCode),
        body: typeof value === 'string' ? value : JSON.stringify(value),
        cookies: response.cookies
      };
      hilog.info(0x0000, 'SmartHomeHttp', '%{public}s %{public}d', path, result.status);
      Http.captureCookie(response.cookies);
      if (result.status === 401 && invalidateOn401) {
        hilog.warn(0x0000, 'SmartHomeHttp', 'clear auth after 401: %{public}s', path);
        Http.clearSession();
      }
      return result;
    } catch (error) {
      const err = error as BusinessError;
      console.warn(`[HTTP] ${method} ${path} error: ${err.message}`);
      return empty;
    } finally {
      httpInst.destroy();
    }
  }

  private static success(result: HttpResult): string | null {
    return result.status >= 200 && result.status < 300 ? result.body : null;
  }

  static getResult(path: string, invalidateOn401: boolean = false): Promise<HttpResult> {
    return Http.request(path, http.RequestMethod.GET, undefined, invalidateOn401);
  }

  static postResult(path: string, body: object, invalidateOn401: boolean = false): Promise<HttpResult> {
    return Http.request(path, http.RequestMethod.POST, body, invalidateOn401);
  }

  static async checkService(): Promise<boolean> {
    const result = await Http.request('/api/health', http.RequestMethod.GET, undefined, false, Http.HEALTH_TIMEOUT);
    return result.status >= 200 && result.status < 300;
  }

  static async get(path: string): Promise<string | null> {
    return Http.success(await Http.getResult(path));
  }

  static async post(path: string, body: object): Promise<string | null> {
    return Http.success(await Http.postResult(path, body));
  }

  static async put(path: string, body: object): Promise<string | null> {
    return Http.success(await Http.request(path, http.RequestMethod.PUT, body));
  }

  static async delete(path: string): Promise<string | null> {
    const body: Record<string, string> = {};
    return Http.success(await Http.request(path, http.RequestMethod.DELETE, body));
  }
}
