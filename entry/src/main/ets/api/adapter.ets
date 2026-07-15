import { Device, DeviceStatus, DeviceType, Sensor, SensorGroup, SensorType } from './types';

type Json = Record<string, Object>;

function text(value: Object | undefined, fallback: string): string {
  return typeof value === 'string' ? value : fallback;
}

export function deviceIcon(type: DeviceType): Resource {
  if (type === DeviceType.FAN) return $r('sys.symbol.fan_fill_1');
  if (type === DeviceType.AC) return $r('sys.symbol.air_fill');
  if (type === DeviceType.DOOR) return $r('sys.symbol.lock');
  if (type === DeviceType.ALARM) return $r('sys.symbol.bell_fill');
  if (type === DeviceType.CURTAIN) return $r('sys.symbol.lock_open_fill');
  return $r('sys.symbol.lightbulb');
}

export function normalizeDevice(raw: Json): Device {
  const type = text(raw.type, DeviceType.LIGHT) as DeviceType;
  const online = text(raw.status, DeviceStatus.OFFLINE) !== DeviceStatus.OFFLINE && raw.online !== false;
  return {
    id: text(raw.id, ''), name: text(raw.name, '未知设备'), type,
    status: online ? DeviceStatus.ONLINE : DeviceStatus.OFFLINE,
    room: text(raw.room, '未知区域'), icon: deviceIcon(type),
    primaryValue: typeof raw.primaryValue === 'number' ? raw.primaryValue : null,
    isOn: online && raw.isOn === true, mode: typeof raw.mode === 'string' ? raw.mode : undefined, online
  };
}

export function normalizeSensor(raw: Json): Sensor {
  const type = text(raw.type, SensorType.ALARM) as SensorType;
  const current = raw.current as Json | null;
  const online = current !== null && raw.online !== false;
  return {
    id: text(raw.id, ''), name: text(raw.name, '未知传感器'), type,
    group: type === SensorType.TEMPERATURE || type === SensorType.HUMIDITY ? SensorGroup.ENVIRONMENT : SensorGroup.SECURITY,
    room: text(raw.room, '未知区域'), icon: type === SensorType.TEMPERATURE ? $r('sys.symbol.thermometer') : type === SensorType.HUMIDITY ? $r('sys.symbol.drop') : $r('sys.symbol.flame_fill'),
    current: online && current ? { value: typeof current.value === 'number' ? current.value : null, unit: text(current.unit, ''), timestamp: typeof current.timestamp === 'number' ? current.timestamp : Date.now() } : null,
    history: [], thresholdMin: typeof raw.thresholdMin === 'number' ? raw.thresholdMin : undefined,
    thresholdMax: typeof raw.thresholdMax === 'number' ? raw.thresholdMax : undefined,
    protocol: 'wifi', isAlert: raw.isAlert === true, online
  };
}
