import { ControlParams, Device, DeviceStatus, DeviceType } from './types';
import { normalizeDevice } from './adapter';
import { Http } from './http';
import { AuthApi, AppUserAccount } from './authApi';

type Json = Record<string, Object>;

interface ControlRequest {
  action: string;
  value?: number;
  mode?: string;
  direction?: number;
  speed?: number;
  position?: number;
  brightness?: number;
  temperature?: number;
}
interface ToggleRequest { isOn: boolean; }
interface DoorRequest { action: string; deviceId: string; }

function offlineDevice(id: string, name: string, type: DeviceType, room: string): Device {
  return {
    id, name, type, room,
    status: DeviceStatus.OFFLINE,
    icon: type === DeviceType.FAN ? $r('sys.symbol.fan_fill_1')
      : type === DeviceType.AC ? $r('sys.symbol.air_fill')
        : type === DeviceType.DOOR ? $r('sys.symbol.lock')
          : type === DeviceType.ALARM ? $r('sys.symbol.bell_fill')
            : type === DeviceType.CURTAIN ? $r('sys.symbol.lock_open_fill')
              : $r('sys.symbol.lightbulb'),
    primaryValue: null,
    isOn: false,
    online: false
  };
}

const DEVICE_INVENTORY: Device[] = [
  offlineDevice('light_01', '客厅主灯', DeviceType.LIGHT, '客厅'),
  offlineDevice('light_05', '客厅氛围灯', DeviceType.LIGHT, '客厅'),
  offlineDevice('ac_01', '客厅空调', DeviceType.AC, '客厅'),
  offlineDevice('door_01', '客厅大门', DeviceType.DOOR, '客厅'),
  offlineDevice('alarm_01', '蜂鸣警报', DeviceType.ALARM, '客厅'),
  offlineDevice('light_02', '厨房灯', DeviceType.LIGHT, '厨房'),
  offlineDevice('light_04', '卫生间灯', DeviceType.LIGHT, '卫生间'),
  offlineDevice('fan_02', '换气扇', DeviceType.FAN, '卫生间'),
  offlineDevice('light_03', '卧室灯', DeviceType.LIGHT, '卧室'),
  offlineDevice('curtain_01', '智能窗帘', DeviceType.CURTAIN, '卧室')
];

export class DeviceApi {
  private static visibleDevices(devices: Device[]): Device[] {
    if (Http.isOfflineMode()) return devices;
    const user: AppUserAccount | null = AuthApi.getCurrentUser();
    if (!user || !user.allowed) return [];
    if (user.role === 'admin' || user.role === 'core') return devices;
    return devices.filter((device: Device): boolean => user.allowedDevices.includes(device.id));
  }

  static getInventory(): Device[] {
    return DeviceApi.visibleDevices(DEVICE_INVENTORY);
  }

  static async getDevices(): Promise<Device[]> {
    const raw = await Http.get('/api/devices');
    if (!raw) return DeviceApi.visibleDevices(DEVICE_INVENTORY);
    try {
      const remote = (JSON.parse(raw) as Json[]).map((item: Json) => normalizeDevice(item));
      return DeviceApi.visibleDevices(remote);
    } catch (_) {
      return DeviceApi.visibleDevices(DEVICE_INVENTORY);
    }
  }

  static async getDevice(id: string): Promise<Device | undefined> {
    return (await DeviceApi.getDevices()).find((item: Device) => item.id === id);
  }

  static async control(id: string, action: string, params: ControlParams): Promise<boolean> {
    if (!DeviceApi.isAllowed(id)) return false;
    const body: ControlRequest = { action };
    if (params.value !== undefined) {
      if (action === 'position') body.position = params.value;
      else if (action === 'set_brightness') body.brightness = params.value;
      else if (action === 'set_temp') body.temperature = params.value;
      else if (action === 'forward' || action === 'reverse' || action === 'set_speed') body.speed = params.value;
      else body.value = params.value;
    }
    if (params.mode !== undefined) body.mode = params.mode;
    if (params.direction !== undefined) body.direction = params.direction;
    if (params.speed !== undefined) body.speed = params.speed;
    const raw = await Http.post(`/api/devices/${id}/control`, body);
    if (!raw) return false;
    try { return (JSON.parse(raw) as Json).success === true; } catch (_) { return false; }
  }

  static async toggle(id: string, isOn: boolean): Promise<boolean> {
    if (!DeviceApi.isAllowed(id)) return false;
    const body: ToggleRequest = { isOn };
    const raw = await Http.post(`/api/devices/${id}/toggle`, body);
    if (!raw) return false;
    try { return (JSON.parse(raw) as Json).success === true; } catch (_) { return false; }
  }

  static async door(action: 'open' | 'close' | 'query'): Promise<boolean> {
    if (!DeviceApi.isAllowed('door_01')) return false;
    const body: DoorRequest = { action, deviceId: 'door_01' };
    const raw = await Http.post('/api/door/control', body);
    if (!raw) return false;
    try { return (JSON.parse(raw) as Json).success === true; } catch (_) { return false; }
  }

  private static isAllowed(id: string): boolean {
    const user: AppUserAccount | null = AuthApi.getCurrentUser();
    if (!user || !user.allowed) return false;
    return user.role === 'admin' || user.role === 'core' || user.allowedDevices.includes(id);
  }
}
