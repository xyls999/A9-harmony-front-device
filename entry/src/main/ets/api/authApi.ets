import { Http, HttpResult } from './http';
import { hilog } from '@kit.PerformanceAnalysisKit';

type Json = Record<string, Object>;

interface AppLoginRequest { id: string; nickname: string; password: string; }
interface PasswordUpdateRequest { password: string; }

export interface AuthActionResult {
  success: boolean;
  message: string;
}

export interface AppUserAccount {
  id: string;
  nickname: string;
  role: string;
  allowed: boolean;
  allowedDevices: string[];
  createdAt: string;
  updatedAt: string;
}

export interface UserLoginRecord {
  id: string;
  loginAt: string;
  ip: string;
  userAgent: string;
  success: boolean;
}

export class AuthApi {
  private static currentUser: AppUserAccount | null = null;

  private static result(success: boolean, message: string): AuthActionResult {
    return { success, message };
  }

  private static message(response: HttpResult, fallback: string): string {
    if (!response.body) return fallback;
    try {
      const value = JSON.parse(response.body) as Json;
      if (typeof value.message === 'string') return value.message;
      if (typeof value.error === 'string') return value.error;
    } catch (_) {}
    return fallback;
  }

  private static allowedDevices(value: Object | undefined): string[] {
    if (Array.isArray(value)) return value.filter((item: Object): boolean => typeof item === 'string') as string[];
    if (typeof value !== 'string' || value.length === 0) return [];
    try {
      const parsed = JSON.parse(value) as Object;
      return Array.isArray(parsed) ? parsed.filter((item: Object): boolean => typeof item === 'string') as string[] : [];
    } catch (_) { return []; }
  }

  private static normalizeUser(raw: Json): AppUserAccount {
    return {
      id: typeof raw.id === 'string' ? raw.id : '',
      nickname: typeof raw.nickname === 'string' ? raw.nickname : '未命名用户',
      role: typeof raw.role === 'string' ? raw.role : 'guest',
      allowed: raw.allowed === true || raw.allowed === 1,
      allowedDevices: AuthApi.allowedDevices(raw.allowed_devices),
      createdAt: typeof raw.created_at === 'string' ? raw.created_at : '',
      updatedAt: typeof raw.updated_at === 'string' ? raw.updated_at : ''
    };
  }

  static getCurrentUser(): AppUserAccount | null { return AuthApi.currentUser; }

  static async authenticateUser(id: string, password: string): Promise<AuthActionResult> {
    Http.clearSession(false);
    const body: AppLoginRequest = { id, nickname: id, password };
    const response = await Http.postResult('/api/app-users/auth', body, false);
    hilog.info(0x0000, 'SmartHomeAuth', 'auth response status=%{public}d', response.status);
    if (response.status === 401) return AuthApi.result(false, '账号或密码错误');
    if (response.status !== 200) return AuthApi.result(false, AuthApi.message(response, '暂时无法登录，请稍后重试'));
    try {
      const value = JSON.parse(response.body) as Json;
      if (value.success !== true || typeof value.user !== 'object') return AuthApi.result(false, '应用用户认证失败');
      AuthApi.currentUser = AuthApi.normalizeUser(value.user as Json);
      if (!AuthApi.currentUser.allowed) {
        AuthApi.currentUser = null;
        Http.clearSession(false);
        return AuthApi.result(false, '该应用账号已被停用');
      }
      AppStorage.setOrCreate<string>('authUserId', AuthApi.currentUser.id);
      AppStorage.setOrCreate<boolean>('isAuthenticated', true);
      hilog.info(0x0000, 'SmartHomeAuth', 'auth accepted allowed=%{public}s', `${AuthApi.currentUser.allowed}`);
      return AuthApi.result(true, '登录成功');
    } catch (_) { return AuthApi.result(false, '服务器返回了无法识别的用户信息'); }
  }

  static async getLoginRecords(): Promise<UserLoginRecord[]> {
    const user = AuthApi.currentUser;
    if (!user) return [];
    const raw = await Http.get(`/api/app-users/${encodeURIComponent(user.id)}/logins`);
    if (!raw) return [];
    try {
      const values = JSON.parse(raw) as Json[];
      return values.map((item: Json, index: number): UserLoginRecord => ({
        id: typeof item.id === 'string' ? item.id : `${index}`,
        loginAt: typeof item.login_at === 'string' ? item.login_at : typeof item.created_at === 'string' ? item.created_at : '',
        ip: typeof item.ip === 'string' ? item.ip : typeof item.ip_address === 'string' ? item.ip_address : '--',
        userAgent: typeof item.user_agent === 'string' ? item.user_agent : 'HarmonyOS 应用',
        success: item.success !== false && item.success !== 0
      }));
    } catch (_) { return []; }
  }

  static async changePassword(currentPassword: string, newPassword: string): Promise<AuthActionResult> {
    const user = AuthApi.currentUser;
    if (!user) return AuthApi.result(false, '登录状态已失效');
    const verifyBody: AppLoginRequest = { id: user.id, nickname: user.nickname, password: currentPassword };
    const verify = await Http.postResult('/api/app-users/auth', verifyBody, false);
    if (verify.status !== 200) return AuthApi.result(false, '当前密码不正确');
    const updateBody: PasswordUpdateRequest = { password: newPassword };
    const updated = await Http.put(`/api/app-users/${encodeURIComponent(user.id)}`, updateBody);
    return AuthApi.result(updated !== null, updated !== null ? '密码已更新' : '密码更新失败');
  }

  static async deleteAccount(): Promise<AuthActionResult> {
    const user = AuthApi.currentUser;
    if (!user) return AuthApi.result(false, '登录状态已失效');
    const deleted = await Http.delete(`/api/app-users/${encodeURIComponent(user.id)}`);
    if (deleted === null) return AuthApi.result(false, '账号删除失败');
    AuthApi.logout();
    return AuthApi.result(true, '账号已删除');
  }

  static logout(): void {
    AuthApi.currentUser = null;
    Http.clearSession();
    AppStorage.setOrCreate<string>('authUserId', '');
  }
}
