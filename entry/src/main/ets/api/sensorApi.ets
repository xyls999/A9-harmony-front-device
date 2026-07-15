import { Sensor } from './types';
import { normalizeSensor } from './adapter';
import { Http } from './http';

type Json = Record<string, Object>;

export class SensorApi {
  static async getSensors(): Promise<Sensor[]> {
    const raw = await Http.get('/api/sensors');
    if (!raw) return [];
    try { return (JSON.parse(raw) as Json[]).map((item: Json) => normalizeSensor(item)); } catch (_) { return []; }
  }

  static async getSensor(id: string): Promise<Sensor | undefined> {
    return (await SensorApi.getSensors()).find((item: Sensor) => item.id === id);
  }

  static async getHistory(id: string): Promise<number[]> {
    const raw = await Http.get(`/api/sensors/history?sensorId=${encodeURIComponent(id)}&hours=24`);
    if (!raw) return [];
    try {
      const value = JSON.parse(raw) as Json;
      return Array.isArray(value.history) ? value.history as number[] : [];
    } catch (_) { return []; }
  }
}
