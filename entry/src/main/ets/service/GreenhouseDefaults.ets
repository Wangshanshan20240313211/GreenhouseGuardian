/**
 * 工程首次启动（本地无持久化数据）时的默认设备、规则与环境初始值。
 */
import {
  Device,
  EnvState,
  Metric,
  Rule,
  CompareOp,
  Snapshot,
  SwitchAction
} from '../model/GreenhouseModel';

export class GreenhouseDefaults {
  static defaultEnv(): EnvState {
    // 植物适宜的初始环境：温度约 26℃、空气湿度约 60%、光照约 5000lux、土壤湿度约 55%
    return {
      temperature: 26,
      humidity: 60,
      illumination: 5000,
      soilMoisture: 55
    };
  }

  static defaultDevices(): Device[] {
    return [
      {
        id: 'fan',
        name: '风机',
        type: 'FAN',
        on: false,
        auto: true,
        desc: '通风降温、降低湿度'
      },
      {
        id: 'humidifier',
        name: '加湿器',
        type: 'HUMIDIFIER',
        on: false,
        auto: true,
        desc: '提升空气湿度'
      },
      {
        id: 'light',
        name: '补光灯',
        type: 'LIGHT',
        on: false,
        auto: true,
        desc: '光照不足时补充照明'
      },
      {
        id: 'pump',
        name: '水泵',
        type: 'PUMP',
        on: false,
        auto: true,
        desc: '土壤干燥时浇水'
      }
    ];
  }

  static defaultRules(): Rule[] {
    return [
      {
        id: 'rule_temp_high',
        name: '高温通风',
        metric: Metric.Temperature,
        operator: CompareOp.Greater,
        threshold: 30,
        targetDeviceId: 'fan',
        action: SwitchAction.TurnOn,
        enabled: true
      },
      {
        id: 'rule_hum_low',
        name: '低湿加湿',
        metric: Metric.Humidity,
        operator: CompareOp.Less,
        threshold: 40,
        targetDeviceId: 'humidifier',
        action: SwitchAction.TurnOn,
        enabled: true
      },
      {
        id: 'rule_light_low',
        name: '光照补光',
        metric: Metric.Illumination,
        operator: CompareOp.Less,
        threshold: 3000,
        targetDeviceId: 'light',
        action: SwitchAction.TurnOn,
        enabled: true
      },
      {
        id: 'rule_soil_dry',
        name: '干燥浇水',
        metric: Metric.SoilMoisture,
        operator: CompareOp.Less,
        threshold: 30,
        targetDeviceId: 'pump',
        action: SwitchAction.TurnOn,
        enabled: true
      }
    ];
  }

  static defaultSnapshot(): Snapshot {
    return {
      env: GreenhouseDefaults.defaultEnv(),
      devices: GreenhouseDefaults.defaultDevices(),
      rules: GreenhouseDefaults.defaultRules(),
      logs: []
    };
  }
}
