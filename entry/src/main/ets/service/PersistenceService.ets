/**
 * 数据持久化服务
 * 使用 Preferences 将温室快照（环境、设备、规则、日志）序列化为 JSON 字符串保存。
 * 应用关闭并重新启动后，从本地偏好设置中恢复业务数据。
 */
import { preferences } from '@kit.ArkData';
import { Context } from '@kit.AbilityKit';
import { LogEntry, Snapshot } from '../model/GreenhouseModel';
import { GreenhouseDefaults } from './GreenhouseDefaults';

const STORE_NAME = 'greenhouse_prefs';
const KEY_SNAPSHOT = 'snapshot';

export class PersistenceService {
  /** 读取本地快照；无数据或数据损坏时回退到默认初始值 */
  static load(context: Context): Snapshot {
    const pref = preferences.getPreferencesSync(context, { name: STORE_NAME });
    const raw = pref.getSync(KEY_SNAPSHOT, '') as string;
    if (!raw) {
      return GreenhouseDefaults.defaultSnapshot();
    }
    try {
      const parsed = JSON.parse(raw) as Snapshot;
      return PersistenceService.normalize(parsed);
    } catch (err) {
      return GreenhouseDefaults.defaultSnapshot();
    }
  }

  /** 保存当前快照到本地偏好设置并刷盘 */
  static save(context: Context, snapshot: Snapshot): void {
    const pref = preferences.getPreferencesSync(context, { name: STORE_NAME });
    pref.putSync(KEY_SNAPSHOT, JSON.stringify(snapshot));
    pref.flush();
  }

  /** 校验解析结果，缺字段时用默认值补齐，避免脏数据导致界面异常 */
  private static normalize(snapshot: Snapshot): Snapshot {
    const fallback = GreenhouseDefaults.defaultSnapshot();
    if (!snapshot.env) {
      snapshot.env = fallback.env;
    }
    if (!Array.isArray(snapshot.devices)) {
      snapshot.devices = fallback.devices;
    }
    if (!Array.isArray(snapshot.rules)) {
      snapshot.rules = fallback.rules;
    }
    if (!Array.isArray(snapshot.logs)) {
      snapshot.logs = [];
    }
    snapshot.logs = snapshot.logs.map((l: LogEntry, i: number): LogEntry => {
      return {
        id: l.id ? l.id : `log_legacy_${i}`,
        time: l.time ? l.time : '',
        message: l.message ? l.message : ''
      };
    });
    return snapshot;
  }
}
