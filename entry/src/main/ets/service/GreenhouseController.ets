/**
 * 温室业务控制器
 * 封装环境仿真漂移、规则联动执行、设备手动控制与规则增删改等核心业务逻辑，
 * 页面组件只负责调用控制器方法并刷新状态，不直接操作底层数据。
 */
import {
  clamp,
  Device,
  EnvState,
  LogEntry,
  Metric,
  Rule,
  Snapshot,
  SwitchAction,
  metricRange
} from '../model/GreenhouseModel';
import { RuleEngine, TriggerRecord } from './RuleEngine';

const MAX_LOGS = 100;

export class GreenhouseController {
  /** 生成 yyyy-MM-dd HH:mm:ss 格式的时间字符串 */
  static nowTime(): string {
    const d = new Date();
    const pad = (n: number): string => (n < 10 ? `0${n}` : `${n}`);
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ` +
      `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
  }

  /** 追加一条运行日志，超出上限时丢弃最早记录 */
  static pushLog(snap: Snapshot, message: string): void {
    const entry: LogEntry = {
      id: `log_${Date.now()}_${snap.logs.length}`,
      time: GreenhouseController.nowTime(),
      message: message
    };
    snap.logs.push(entry);
    while (snap.logs.length > MAX_LOGS) {
      snap.logs.shift();
    }
  }

  /**
   * 越限报警评估：温度过高（>35℃）、湿度过大（>80%）、
   * 土壤缺水（<20%）、土壤过湿积水（>85%）。
   * 返回当前触发的报警描述列表，纯逻辑，可独立测试。
   */
  static evaluateAlarms(env: EnvState): string[] {
    const alarms: string[] = [];
    if (env.temperature > 35) {
      alarms.push(`温度过高（${Math.round(env.temperature)}℃ > 35℃），请及时通风降温`);
    }
    if (env.humidity > 80) {
      alarms.push(`湿度过大（${Math.round(env.humidity)}% > 80%），注意通风排湿`);
    }
    if (env.soilMoisture < 20) {
      alarms.push(`土壤缺水（${Math.round(env.soilMoisture)}% < 20%），请及时浇水`);
    }
    if (env.soilMoisture > 85) {
      alarms.push(`土壤过湿（${Math.round(env.soilMoisture)}% > 85%），注意通风降湿、防止积水烂根`);
    }
    return alarms;
  }

  /** 删除指定日志条目 */
  static removeLog(snap: Snapshot, logId: string): void {
    const index = snap.logs.findIndex((l: LogEntry) => l.id === logId);
    if (index >= 0) {
      snap.logs.splice(index, 1);
    }
  }

  /** 清空全部运行日志 */
  static clearLogs(snap: Snapshot): void {
    snap.logs = [];
  }

  /**
   * 环境漂移：未受设备作用时环境做随机游走；
   * 已开启的执行设备按其功能对环境指标产生正向 / 负向作用，结果收敛到合法区间。
   */
  static driftEnv(env: EnvState, devices: Device[], random: () => number): EnvState {
    const next: EnvState = {
      temperature: env.temperature,
      humidity: env.humidity,
      illumination: env.illumination,
      soilMoisture: env.soilMoisture
    };
    next.temperature += (random() - 0.5) * 1.0;
    next.humidity += (random() - 0.5) * 1.2;
    next.illumination += (random() - 0.5) * 200;
    next.soilMoisture += (random() - 0.5) * 1.0;

    // 均值回复：未被设备干预时，环境向植物适宜的舒适基准缓慢拉回，
    // 避免随机游走长期发散到极端区间，保证初始状态始终适宜作物生长。
    const pull = (v: number, base: number, rate: number): number => v + (base - v) * rate;
    next.temperature = pull(next.temperature, 26, 0.05);
    next.humidity = pull(next.humidity, 60, 0.05);
    next.illumination = pull(next.illumination, 5000, 0.04);
    next.soilMoisture = pull(next.soilMoisture, 55, 0.05);

    for (const device of devices) {
      if (!device.on) {
        continue;
      }
      switch (device.type) {
        case 'FAN':
          next.temperature -= 0.8;
          next.humidity -= 0.6;
          break;
        case 'HUMIDIFIER':
          next.humidity += 1.2;
          break;
        case 'LIGHT':
          next.illumination += 150;
          break;
        case 'PUMP':
          next.soilMoisture += 1.5;
          break;
        default:
          break;
      }
    }

    next.temperature = clamp(next.temperature, metricRange(Metric.Temperature)[0],
      metricRange(Metric.Temperature)[1]);
    next.humidity = clamp(next.humidity, metricRange(Metric.Humidity)[0],
      metricRange(Metric.Humidity)[1]);
    next.illumination = clamp(next.illumination, metricRange(Metric.Illumination)[0],
      metricRange(Metric.Illumination)[1]);
    next.soilMoisture = clamp(next.soilMoisture, metricRange(Metric.SoilMoisture)[0],
      metricRange(Metric.SoilMoisture)[1]);
    return next;
  }

  /**
   * 推进一个仿真周期：环境漂移 → 规则评估 → 执行触发动作 → 写入日志。
   * 返回本次被触发的规则记录，供界面与测试核验。
   */
  static tick(snap: Snapshot, random: () => number): TriggerRecord[] {
    snap.env = GreenhouseController.driftEnv(snap.env, snap.devices, random);
    const triggers = RuleEngine.evaluate(snap.env, snap.devices, snap.rules);
    for (const trigger of triggers) {
      const device = snap.devices.find((d: Device) => d.id === trigger.deviceId);
      if (!device) {
        continue;
      }
      device.on = trigger.action === SwitchAction.TurnOn;
      const actionText = trigger.action === SwitchAction.TurnOn ? '开启' : '关闭';
      GreenhouseController.pushLog(snap,
        `规则「${trigger.ruleName}」触发：${actionText}${device.name}（${trigger.reason}）`);
    }
    return triggers;
  }

  /** 手动切换设备开关；手动操作后设备转为手动模式，不再被规则自动改写 */
  static toggleDevice(snap: Snapshot, deviceId: string, on: boolean): void {
    const device = snap.devices.find((d: Device) => d.id === deviceId);
    if (!device) {
      return;
    }
    device.on = on;
    device.auto = false;
    const actionText = on ? '手动开启' : '手动关闭';
    GreenhouseController.pushLog(snap, `${actionText}${device.name}，已切换为手动控制`);
  }

  /** 切换设备是否允许规则自动控制 */
  static setDeviceAuto(snap: Snapshot, deviceId: string, auto: boolean): void {
    const device = snap.devices.find((d: Device) => d.id === deviceId);
    if (!device) {
      return;
    }
    device.auto = auto;
    GreenhouseController.pushLog(snap, `${device.name}已${auto ? '接入自动联动' : '退出自动联动'}`);
  }

  /** 新增或更新规则；id 已存在则覆盖，否则追加 */
  static upsertRule(snap: Snapshot, rule: Rule): void {
    const index = snap.rules.findIndex((r: Rule) => r.id === rule.id);
    if (index >= 0) {
      snap.rules[index] = rule;
      GreenhouseController.pushLog(snap, `规则「${rule.name}」已更新`);
    } else {
      snap.rules.push(rule);
      GreenhouseController.pushLog(snap, `新增规则「${rule.name}」`);
    }
  }

  /** 删除指定规则 */
  static removeRule(snap: Snapshot, ruleId: string): void {
    const index = snap.rules.findIndex((r: Rule) => r.id === ruleId);
    if (index >= 0) {
      const removed = snap.rules.splice(index, 1)[0];
      GreenhouseController.pushLog(snap, `删除规则「${removed.name}」`);
    }
  }

  /** 启用 / 停用规则 */
  static toggleRule(snap: Snapshot, ruleId: string, enabled: boolean): void {
    const rule = snap.rules.find((r: Rule) => r.id === ruleId);
    if (!rule) {
      return;
    }
    rule.enabled = enabled;
    GreenhouseController.pushLog(snap, `规则「${rule.name}」已${enabled ? '启用' : '停用'}`);
  }
}
