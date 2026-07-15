import { Http } from './http';
import { normalizeDevice, normalizeSensor } from './adapter';
import {
  AlarmLinkage, AlertMessage, AreaStatus, BathroomFan, BedroomCurtain, CheckResult, Device,
  DeviceOnlineRate, DeviceType, KitchenAlarm, KitchenSmoke, KitchenThermal, LightStat, MetricValue,
  OperationRecord, RagStats, Sensor, Stats
} from './types';

type Json = Record<string, Object>;

interface VoiceRequest { text: string; }
interface TtsRequest { text: string; }
interface AreaDefinition { id: string; name: string; }

const AREAS: AreaDefinition[] = [
  { id: 'living_room', name: '客厅' },
  { id: 'kitchen', name: '厨房' },
  { id: 'bathroom', name: '卫生间' },
  { id: 'bedroom', name: '卧室' }
];

function sensorMetric(sensor: Sensor | undefined, threshold: number): MetricValue {
  return {
    value: sensor?.current?.value ?? null,
    unit: sensor?.current?.unit ?? '',
    online: sensor?.online === true,
    is_alert: sensor?.isAlert === true,
    threshold
  };
}

export class V5Api {
  private static async getJson<T>(path: string): Promise<T | null> {
    const raw = await Http.get(path);
    if (!raw) return null;
    try { return JSON.parse(raw) as T; } catch (_) { return null; }
  }

  static async getStats(): Promise<Stats | null> {
    const value = await V5Api.getJson<Json>('/api/status');
    if (!value) return null;
    const rawDevices = Array.isArray(value.devices) ? value.devices as Json[] : [];
    const rawSensors = Array.isArray(value.sensors) ? value.sensors as Json[] : [];
    const devices = rawDevices.map((item: Json): Device => normalizeDevice(item));
    const sensors = rawSensors.map((item: Json): Sensor => normalizeSensor(item));
    const online = devices.filter((item: Device): boolean => item.online).length;
    const rate: DeviceOnlineRate = {
      total: devices.length,
      online,
      offline: Math.max(0, devices.length - online),
      rate: devices.length > 0 ? Math.round(online / devices.length * 100) : 0
    };

    const rawZones = Array.isArray(value.hardwareZones) ? value.hardwareZones as Json[] : [];
    const areaConnectivity: Record<string, AreaStatus> = {};
    AREAS.forEach((definition: AreaDefinition): void => {
      const zone = rawZones.find((item: Json): boolean => item.id === definition.id);
      const area: AreaStatus = {
        id: definition.id,
        name: definition.name,
        ip: zone && typeof zone.ip === 'string' ? zone.ip : '',
        port: zone && typeof zone.port === 'number' ? zone.port : 0,
        deviceType: zone && typeof zone.deviceType === 'string' ? zone.deviceType : '',
        online: zone?.online === true,
        lastSeen: zone && typeof zone.lastSeen === 'string' ? zone.lastSeen : null,
        devices: devices.filter((item: Device): boolean => item.room === definition.name),
        sensors: sensors.filter((item: Sensor): boolean => item.room === definition.name)
      };
      areaConnectivity[definition.id] = area;
    });

    const temp = sensors.find((item: Sensor): boolean => item.id === 'temp_01');
    const humid = sensors.find((item: Sensor): boolean => item.id === 'humid_01');
    const smoke = sensors.find((item: Sensor): boolean => item.id === 'smoke_01');
    const heat = sensors.find((item: Sensor): boolean => item.id === 'heat_01');
    const alarm = sensors.find((item: Sensor): boolean => item.id === 'air_01');
    const fan = devices.find((item: Device): boolean => item.id === 'fan_02');
    const curtain = devices.find((item: Device): boolean => item.id === 'curtain_01');

    const kitchenSmoke: KitchenSmoke = {
      smoke_level: smoke?.current?.value ?? null,
      smoke_alarm: smoke?.online ? smoke.isAlert : null,
      online: smoke?.online === true,
      description: smoke?.online ? (smoke.isAlert ? '检测到烟雾告警' : '状态正常') : null
    };
    const kitchenThermal: KitchenThermal = {
      thermal_mv: heat?.current?.value ?? null,
      temp_alarm: heat?.online ? heat.isAlert : null,
      online: heat?.online === true,
      threshold_mv: 1400,
      description: heat?.online ? (heat.isAlert ? '热敏告警' : '状态正常') : null
    };
    const kitchenAlarm: KitchenAlarm = {
      alarm: alarm?.online ? (alarm.isAlert ? 1 : 0) : null,
      online: alarm?.online === true,
      description: alarm?.online ? (alarm.isAlert ? '联动告警' : '状态正常') : null
    };
    const bathroomFan: BathroomFan = {
      motor_running: fan?.online ? fan.isOn : null,
      motor_speed: fan?.online ? fan.primaryValue : null,
      motor_direction: null,
      online: fan?.online === true,
      direction_label: fan?.mode ?? null
    };
    const bedroomCurtain: BedroomCurtain = {
      position: curtain?.online ? curtain.primaryValue : null,
      moving: curtain?.online ? curtain.mode === 'moving' : null,
      homed: null,
      close_limit: null,
      open_limit: null,
      online: curtain?.online === true
    };
    const lights: Record<string, LightStat> = {};
    devices.filter((item: Device): boolean => item.type === DeviceType.LIGHT)
      .forEach((item: Device): void => {
        const light: LightStat = {
          name: item.name,
          room: item.room,
          brightness: item.primaryValue,
          is_on: item.online ? item.isOn : null,
          online: item.online
        };
        lights[item.id] = light;
      });
    const rawAlerts = Array.isArray(value.alerts) ? value.alerts as Json[] : [];
    const linkage: AlarmLinkage = {
      last_kitchen_alarm: 0,
      buzzer_triggered: alarm?.online ? alarm.isAlert : null,
      udp_listening: false,
      events_24h: rawAlerts.length,
      rule: '服务端告警联动'
    };
    const timestamp = typeof value.lastGatewayPoll === 'string' ? value.lastGatewayPoll :
      typeof value.lastGatewayPoll === 'number' ? new Date(value.lastGatewayPoll).toLocaleString() : '';
    return {
      timestamp,
      poll_interval_kitchen: 0,
      poll_interval_other: 0,
      device_online_rate: rate,
      area_connectivity: areaConnectivity,
      living_temperature: sensorMetric(temp, 28),
      living_humidity: sensorMetric(humid, 70),
      kitchen_smoke: kitchenSmoke,
      kitchen_thermal: kitchenThermal,
      kitchen_alarm: kitchenAlarm,
      bathroom_fan: bathroomFan,
      bedroom_curtain: bedroomCurtain,
      all_lights: lights,
      alarm_linkage: linkage
    };
  }

  static async getCheck(): Promise<CheckResult | null> {
    const value = await V5Api.getJson<Json>('/api/check');
    if (!value) return null;
    return {
      timestamp: typeof value.timestamp === 'string' ? value.timestamp : '',
      onlineCount: typeof value.online_count === 'number' ? value.online_count : 0,
      offlineCount: typeof value.offline_count === 'number' ? value.offline_count : 0,
      areas: Array.isArray(value.areas) ? value.areas as AreaStatus[] : [],
      message: typeof value.message === 'string' ? value.message : '设备检查完成'
    };
  }

  static async getAlerts(): Promise<AlertMessage[]> {
    const values = await V5Api.getJson<Json[]>('/api/alerts');
    if (!values) return [];
    return values.map((item: Json, index: number): AlertMessage => {
      let level: 'info' | 'warning' | 'danger' = 'info';
      if (item.level === 'danger') level = 'danger';
      else if (item.level === 'warning') level = 'warning';
      return {
        id: typeof item.id === 'string' ? item.id : `${index}`,
        source: typeof item.source === 'string' ? item.source : '远程服务',
        content: typeof item.content === 'string' ? item.content : typeof item.message === 'string' ? item.message : '告警事件',
        level,
        timestamp: typeof item.timestamp === 'number' ? item.timestamp :
          typeof item.timestamp === 'string' ? Date.parse(item.timestamp) : Date.now(),
        isRead: item.isRead === true || item.is_read === true
      };
    });
  }

  static async getOperations(): Promise<OperationRecord[]> {
    const values = await V5Api.getJson<Json[]>('/api/operations');
    if (!values) return [];
    return values.map((item: Json, index: number): OperationRecord => {
      const deviceId = typeof item.deviceId === 'string' ? item.deviceId : '未知设备';
      const timestampText = typeof item.timestamp === 'string' ? item.timestamp : '';
      const result = typeof item.result === 'string' ? item.result : '';
      return {
        id: `${deviceId}_${timestampText}_${index}`,
        deviceName: deviceId,
        action: typeof item.action === 'string' ? item.action : 'unknown',
        success: result === 'ok' || item.success === true,
        timestamp: timestampText ? Date.parse(timestampText) : Date.now(),
        message: result || (typeof item.message === 'string' ? item.message : '无返回信息')
      };
    });
  }

  static async getRagStats(): Promise<RagStats | null> {
    const value = await V5Api.getJson<Json>('/api/rag/stats');
    if (!value || typeof value.error === 'string') return { exactCommands: 0, documents: 0, available: false };
    return {
      exactCommands: typeof value.exact_commands === 'number' ? value.exact_commands : 0,
      documents: typeof value.documents === 'number' ? value.documents : 0,
      available: value.available !== false
    };
  }

  static async voiceInput(text: string): Promise<string | null> {
    const body: VoiceRequest = { text };
    const raw = await Http.post('/api/voice/input', body);
    if (!raw) return null;
    try {
      const value = JSON.parse(raw) as Json;
      return typeof value.reply === 'string' ? value.reply : typeof value.content === 'string' ? value.content : null;
    } catch (_) { return null; }
  }

  static async speak(text: string): Promise<boolean> {
    const body: TtsRequest = { text };
    return (await Http.post('/api/tts/speak', body)) !== null;
  }
}
