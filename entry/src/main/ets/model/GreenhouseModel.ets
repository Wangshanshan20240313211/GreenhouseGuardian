/**
 * 智控温室 —— 核心数据模型
 * 对应报告“3.2 数据设计”中的主要数据对象。
 */

/** 环境指标类型 */
export enum Metric {
  Temperature = 'temperature',
  Humidity = 'humidity',
  Illumination = 'illumination',
  SoilMoisture = 'soilMoisture'
}

/** 比较运算符 */
export enum CompareOp {
  Greater = '>',
  Less = '<'
}

/** 规则执行动作 */
export enum SwitchAction {
  TurnOn = 'ON',
  TurnOff = 'OFF'
}

/** 执行设备（风机 / 加湿器 / 补光灯 / 水泵） */
export interface Device {
  id: string;
  name: string;
  type: string;
  on: boolean;
  auto: boolean;
  desc: string;
}

/** 温室环境采样状态 */
export interface EnvState {
  temperature: number;
  humidity: number;
  illumination: number;
  soilMoisture: number;
}

/** 联动规则：当某项指标满足条件时，对指定设备执行开 / 关动作 */
export interface Rule {
  id: string;
  name: string;
  metric: Metric;
  operator: CompareOp;
  threshold: number;
  targetDeviceId: string;
  action: SwitchAction;
  enabled: boolean;
}

/** 运行日志条目 */
export interface LogEntry {
  id: string;
  time: string;
  message: string;
}

/** 持久化快照：应用关闭重启后据此恢复全部业务数据 */
export interface Snapshot {
  env: EnvState;
  devices: Device[];
  rules: Rule[];
  logs: LogEntry[];
}

/** 指标中文名称 */
export function metricLabel(metric: Metric): string {
  switch (metric) {
    case Metric.Temperature:
      return '温度';
    case Metric.Humidity:
      return '湿度';
    case Metric.Illumination:
      return '光照';
    case Metric.SoilMoisture:
      return '土壤湿度';
    default:
      return '未知指标';
  }
}

/** 指标单位 */
export function metricUnit(metric: Metric): string {
  switch (metric) {
    case Metric.Temperature:
      return '℃';
    case Metric.Humidity:
      return '%';
    case Metric.Illumination:
      return 'lux';
    case Metric.SoilMoisture:
      return '%';
    default:
      return '';
  }
}

/** 指标取值区间（用于边界约束与 Mock 漂移） */
export function metricRange(metric: Metric): number[] {
  switch (metric) {
    case Metric.Temperature:
      return [0, 50];
    case Metric.Humidity:
      return [0, 100];
    case Metric.Illumination:
      return [0, 10000];
    case Metric.SoilMoisture:
      return [0, 100];
    default:
      return [0, 100];
  }
}

/** 数值收敛到 [min, max] 区间 */
export function clamp(value: number, min: number, max: number): number {
  if (Number.isNaN(value)) {
    return min;
  }
  return Math.min(max, Math.max(min, value));
}
