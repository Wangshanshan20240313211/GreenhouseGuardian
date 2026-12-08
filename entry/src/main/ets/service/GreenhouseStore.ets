/**
 * 全局单例仓库
 * 在主页面与规则编辑页之间共享同一份温室快照，并统一负责持久化读写。
 */
import { Context } from '@kit.AbilityKit';
import { Snapshot } from '../model/GreenhouseModel';
import { GreenhouseDefaults } from './GreenhouseDefaults';
import { PersistenceService } from './PersistenceService';

export class GreenhouseStore {
  private static instance: GreenhouseStore | null = null;
  private context: Context | null = null;
  private snapshot: Snapshot = GreenhouseDefaults.defaultSnapshot();

  private constructor() {
  }

  static getInstance(): GreenhouseStore {
    if (GreenhouseStore.instance === null) {
      GreenhouseStore.instance = new GreenhouseStore();
    }
    return GreenhouseStore.instance;
  }

  /** 应用启动时加载本地数据 */
  init(context: Context): void {
    this.context = context;
    this.snapshot = PersistenceService.load(context);
  }

  /** 业务数据变更后调用，写入本地偏好设置 */
  persist(): void {
    if (this.context !== null) {
      PersistenceService.save(this.context, this.snapshot);
    }
  }

  getSnapshot(): Snapshot {
    return this.snapshot;
  }
}
