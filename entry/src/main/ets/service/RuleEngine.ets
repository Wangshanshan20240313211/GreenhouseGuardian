/**
 * 规则引擎（纯逻辑，不依赖 UI）
 * 负责根据当前环境状态与已启用规则，判断需要触发的设备动作。
 * 该类可在 ohosTest 中直接进行正常 / 边界 / 异常三类单元测试。
 */
import {
  CompareOp,
  Device,
  EnvState,
  Metric,
  Rule,
  SwitchAction,
  metricLabel,
  metricUnit
} from '../model/GreenhouseModel';

/** 一次规则触发记录 */
export interface TriggerRecord {
  ruleId: string;
  ruleName: string;
  deviceId: string;
  action: SwitchAction;
  reason: string;
}

export class RuleEngine {
  /** 读取环境中指定指标的数值 */
  static readMetric(env: EnvState, metric: Metric): number {
    switch (metric) {
      case Metric.Temperature:
        return env.temperature;
      case Metric.Humidity:
        return env.humidity;
      case Metric.Illumination:
        return env.illumination;
      case Metric.SoilMoisture:
        return env.soilMoisture;
      default:
        return NaN;
    }
  }

  /** 判断指标是否满足规则条件 */
  static isSatisfied(env: EnvState, rule: Rule): boolean {
    const value = RuleEngine.readMetric(env, rule.metric);
    if (Number.isNaN(value) || Number.isNaN(rule.threshold)) {
      return false;
    }
    if (rule.operator === CompareOp.Greater) {
      return value > rule.threshold;
    }
    return value < rule.threshold;
  }

  /**
   * 评估全部规则，返回本次需要执行的动作记录。
   * 仅当设备当前状态与规则目标动作不一致时才记录触发，避免重复操作。
   */
  static evaluate(env: EnvState, devices: Device[], rules: Rule[]): TriggerRecord[] {
    const records: TriggerRecord[] = [];
    for (const rule of rules) {
      if (!rule.enabled) {
        continue;
      }
      const target = devices.find((device: Device) => device.id === rule.targetDeviceId);
      if (!target) {
        continue;
      }
      if (!target.auto) {
        continue;
      }
      if (!RuleEngine.isSatisfied(env, rule)) {
        continue;
      }
      const shouldOn = rule.action === SwitchAction.TurnOn;
      if (target.on !== shouldOn) {
        const reason = `${metricLabel(rule.metric)}${rule.operator}${rule.threshold}${metricUnit(rule.metric)}`;
        records.push({
          ruleId: rule.id,
          ruleName: rule.name,
          deviceId: target.id,
          action: rule.action,
          reason: reason
        });
      }
    }
    return records;
  }
}
