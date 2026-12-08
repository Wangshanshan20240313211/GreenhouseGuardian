/**
 * 规则引擎单元测试：覆盖正常、边界、异常三类情况。
 * 正常：指标越限时正确触发目标设备动作；
 * 边界：指标恰好等于阈值时不触发；
 * 异常：规则目标设备不存在、规则已停用时不触发且不报错。
 */
import { describe, it, expect } from '@ohos/hypium';
import { RuleEngine } from '../../../main/ets/service/RuleEngine';
import {
  CompareOp,
  Device,
  EnvState,
  Metric,
  Rule,
  SwitchAction
} from '../../../main/ets/model/GreenhouseModel';

function makeDevice(id: string, on: boolean): Device {
  return { id: id, name: id, type: 'FAN', on: on, auto: true, desc: '测试设备' };
}

function makeRule(metric: Metric, operator: CompareOp, threshold: number,
  targetDeviceId: string, action: SwitchAction, enabled: boolean): Rule {
  return {
    id: `rule_${metric}`,
    name: '测试规则',
    metric: metric,
    operator: operator,
    threshold: threshold,
    targetDeviceId: targetDeviceId,
    action: action,
    enabled: enabled
  };
}

function baseEnv(): EnvState {
  return { temperature: 28, humidity: 55, illumination: 4000, soilMoisture: 45 };
}

export default function ruleEngineTest() {
  describe('RuleEngineTest', () => {
    it('normal_temperature_over_threshold_triggers_fan', 0, () => {
      const env: EnvState = { ...baseEnv(), temperature: 32 };
      const devices: Device[] = [makeDevice('fan', false)];
      const rules: Rule[] = [
        makeRule(Metric.Temperature, CompareOp.Greater, 30, 'fan', SwitchAction.TurnOn, true)
      ];
      const records = RuleEngine.evaluate(env, devices, rules);
      expect(records.length).assertEqual(1);
      expect(records[0].deviceId).assertEqual('fan');
      expect(records[0].action).assertEqual(SwitchAction.TurnOn);
    });

    it('normal_low_humidity_triggers_humidifier', 0, () => {
      const env: EnvState = { ...baseEnv(), humidity: 35 };
      const devices: Device[] = [makeDevice('humidifier', false)];
      const rules: Rule[] = [
        makeRule(Metric.Humidity, CompareOp.Less, 40, 'humidifier', SwitchAction.TurnOn, true)
      ];
      const records = RuleEngine.evaluate(env, devices, rules);
      expect(records.length).assertEqual(1);
      expect(records[0].deviceId).assertEqual('humidifier');
    });

    it('boundary_equal_threshold_does_not_trigger', 0, () => {
      const env: EnvState = { ...baseEnv(), temperature: 30 };
      const devices: Device[] = [makeDevice('fan', false)];
      const rules: Rule[] = [
        makeRule(Metric.Temperature, CompareOp.Greater, 30, 'fan', SwitchAction.TurnOn, true)
      ];
      const records = RuleEngine.evaluate(env, devices, rules);
      expect(records.length).assertEqual(0);
    });

    it('boundary_equal_lower_threshold_does_not_trigger', 0, () => {
      const env: EnvState = { ...baseEnv(), humidity: 40 };
      const devices: Device[] = [makeDevice('humidifier', false)];
      const rules: Rule[] = [
        makeRule(Metric.Humidity, CompareOp.Less, 40, 'humidifier', SwitchAction.TurnOn, true)
      ];
      const records = RuleEngine.evaluate(env, devices, rules);
      expect(records.length).assertEqual(0);
    });

    it('abnormal_target_device_missing_no_trigger', 0, () => {
      const env: EnvState = { ...baseEnv(), temperature: 35 };
      const devices: Device[] = [makeDevice('fan', false)];
      const rules: Rule[] = [
        makeRule(Metric.Temperature, CompareOp.Greater, 30, 'nonexistent', SwitchAction.TurnOn, true)
      ];
      const records = RuleEngine.evaluate(env, devices, rules);
      expect(records.length).assertEqual(0);
    });

    it('abnormal_disabled_rule_no_trigger', 0, () => {
      const env: EnvState = { ...baseEnv(), temperature: 35 };
      const devices: Device[] = [makeDevice('fan', false)];
      const rules: Rule[] = [
        makeRule(Metric.Temperature, CompareOp.Greater, 30, 'fan', SwitchAction.TurnOn, false)
      ];
      const records = RuleEngine.evaluate(env, devices, rules);
      expect(records.length).assertEqual(0);
    });
  });
}
