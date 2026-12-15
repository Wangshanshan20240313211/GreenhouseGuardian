/**
 * 应用主页面：总览 / 设备 / 规则 / 记录 四个标签页。
 * 通过全局仓库共享数据，变更后写回 Preferences 持久化。
 */
import { router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { vibrator } from '@kit.SensorServiceKit';
import {
  Device,
  EnvState,
  LogEntry,
  Metric,
  Rule,
  metricLabel,
  metricUnit
} from '../model/GreenhouseModel';
import { GreenhouseController } from '../service/GreenhouseController';
import { GreenhouseDefaults } from '../service/GreenhouseDefaults';
import { GreenhouseStore } from '../service/GreenhouseStore';
import { Beeper } from '../service/Beeper';
import { EnvGauge } from '../view/EnvGauge';
import { DeviceCard } from '../view/DeviceCard';
import { RuleCard } from '../view/RuleCard';

@Entry
@Component
struct Index {
  @State env: EnvState = GreenhouseDefaults.defaultEnv();
  @State devices: Device[] = [];
  @State rules: Rule[] = [];
  @State logs: LogEntry[] = [];
  @State currentTab: number = 0;
  @State alarms: string[] = [];
  @State soundOn: boolean = true;
  private timer: number | undefined = undefined;
  private lastAlarmCount: number = 0;

  aboutToAppear(): void {
    const store = GreenhouseStore.getInstance();
    store.init(getContext(this));
    this.refreshState();
    this.timer = setInterval(() => {
      this.autoTick();
    }, 3000);
  }

  onPageShow(): void {
    this.refreshState();
  }

  aboutToDisappear(): void {
    if (this.timer !== undefined) {
      clearInterval(this.timer);
    }
  }

  /** 从仓库复制最新快照到页面状态，驱动界面刷新 */
  private refreshState(): void {
    const snap = GreenhouseStore.getInstance().getSnapshot();
    const env: EnvState = {
      temperature: snap.env.temperature,
      humidity: snap.env.humidity,
      illumination: snap.env.illumination,
      soilMoisture: snap.env.soilMoisture
    };
    this.env = env;
    this.devices = snap.devices.map((d: Device): Device => {
      return { id: d.id, name: d.name, type: d.type, on: d.on, auto: d.auto, desc: d.desc };
    });
    this.rules = snap.rules.map((r: Rule): Rule => {
      return {
        id: r.id, name: r.name, metric: r.metric, operator: r.operator,
        threshold: r.threshold, targetDeviceId: r.targetDeviceId, action: r.action, enabled: r.enabled
      };
    });
    this.logs = snap.logs.map((l: LogEntry): LogEntry => {
      return { id: l.id, time: l.time, message: l.message };
    });
    this.refreshAlarms();
  }

  /** 重新评估越限报警；新增报警时按开关触发蜂鸣（震动）提醒 */
  private refreshAlarms(): void {
    const next = GreenhouseController.evaluateAlarms(this.env);
    if (this.soundOn && next.length > this.lastAlarmCount) {
      this.beep();
    }
    this.lastAlarmCount = next.length;
    this.alarms = next;
  }

  /** 蜂鸣提醒：优先播放合成提示音，音频不可用时回退短促震动，失败静默 */
  private beep(): void {
    Beeper.playBeep().catch(() => {
    });
    try {
      vibrator.startVibration(
        { type: 'time', duration: 300 },
        { id: 0, usage: 'physicalFeedback' }
      ).catch(() => {
      });
    } catch (err) {
    }
  }

  private persistAndRefresh(): void {
    GreenhouseStore.getInstance().persist();
    this.refreshState();
  }

  /** 自动推进一个仿真周期 */
  private autoTick(): void {
    const store = GreenhouseStore.getInstance();
    GreenhouseController.tick(store.getSnapshot(), Math.random);
    store.persist();
    this.refreshState();
  }

  private handleToggleDevice(id: string, on: boolean): void {
    GreenhouseController.toggleDevice(GreenhouseStore.getInstance().getSnapshot(), id, on);
    this.persistAndRefresh();
  }

  private handleAutoChange(id: string, auto: boolean): void {
    GreenhouseController.setDeviceAuto(GreenhouseStore.getInstance().getSnapshot(), id, auto);
    this.persistAndRefresh();
  }

  private handleToggleRule(id: string, enabled: boolean): void {
    GreenhouseController.toggleRule(GreenhouseStore.getInstance().getSnapshot(), id, enabled);
    this.persistAndRefresh();
  }

  private handleDeleteRule(id: string): void {
    GreenhouseController.removeRule(GreenhouseStore.getInstance().getSnapshot(), id);
    this.persistAndRefresh();
  }

  /** 判断某指标当前是否触发越限报警 */
  private alarmFor(metric: Metric): boolean {
    switch (metric) {
      case Metric.Temperature:
        return this.env.temperature > 35;
      case Metric.Humidity:
        return this.env.humidity > 80;
      case Metric.SoilMoisture:
        return this.env.soilMoisture < 20 || this.env.soilMoisture > 85;
      default:
        return false;
    }
  }

  private handleDeleteLog(logId: string): void {
    GreenhouseController.removeLog(GreenhouseStore.getInstance().getSnapshot(), logId);
    this.persistAndRefresh();
  }

  private confirmClearLogs(): void {
    AlertDialog.show({
      message: '确定清空全部运行记录吗？此操作不可恢复。',
      primaryButton: {
        value: '清空',
        action: () => {
          this.handleClearLogs();
        }
      },
      secondaryButton: {
        value: '取消',
        action: () => {
        }
      }
    });
  }

  private handleClearLogs(): void {
    GreenhouseController.clearLogs(GreenhouseStore.getInstance().getSnapshot());
    this.persistAndRefresh();
  }

  private openRuleEditor(rule: Rule | null): void {
    const params: Record<string, string> = {};
    if (rule !== null) {
      params.ruleId = rule.id;
    }
    router.pushUrl({ url: 'pages/RuleEditPage', params: params })
      .catch((err: BusinessError) => {
        console.error(`跳转规则编辑页失败：Code ${err.code}, Message ${err.message}`);
      });
  }

  private deviceName(id: string): string {
    const device = this.devices.find((d: Device) => d.id === id);
    return device ? device.name : '未知设备';
  }

  private isWarn(metric: Metric): boolean {
    switch (metric) {
      case Metric.Temperature:
        return this.env.temperature > 30;
      case Metric.Humidity:
        return this.env.humidity < 40;
      case Metric.Illumination:
        return this.env.illumination < 3000;
      case Metric.SoilMoisture:
        return this.env.soilMoisture < 30;
      default:
        return false;
    }
  }

  @Builder
  tabItem(title: string) {
    Column() {
      Text(title)
        .fontSize(14)
        .fontColor($r('app.color.text_main'));
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center);
  }

  @Builder
  logEntry(entry: LogEntry) {
    Row({ space: 8 }) {
      Text(entry.time)
        .fontSize(11)
        .fontColor($r('app.color.text_sub'));
      Text(entry.message)
        .fontSize(12)
        .fontColor($r('app.color.text_main'))
        .layoutWeight(1);
      Button('删除')
        .fontSize(11)
        .height(26)
        .fontColor($r('app.color.warn'))
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.handleDeleteLog(entry.id);
        });
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 });
  }

  build() {
    Column({ space: 12 }) {
      // 顶部标题栏
      Row() {
        Column({ space: 4 }) {
          Text('智控温室')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_main'));
          Text('智能场景规则编排与交互仿真')
            .fontSize(12)
            .fontColor($r('app.color.text_sub'));
        }
        .alignItems(HorizontalAlign.Start);
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 4 });

      // 越限报警横幅：列出当前报警项，蜂鸣提醒可开关
      if (this.alarms.length > 0) {
        Column({ space: 6 }) {
          Row({ space: 8 }) {
            Text('越限报警')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.alarm'));
            Blank();
            Text('蜂鸣提醒')
              .fontSize(12)
              .fontColor($r('app.color.text_sub'));
            Toggle({ type: ToggleType.Switch, isOn: this.soundOn })
              .onChange((isOn: boolean) => {
                this.soundOn = isOn;
              });
          }
          .width('100%');
          ForEach(this.alarms, (alarm: string) => {
            Text(`· ${alarm}`)
              .fontSize(12)
              .fontColor($r('app.color.alarm'));
          }, (alarm: string) => alarm);
        }
        .width('100%')
        .padding(12)
        .margin({ left: 16, right: 16 })
        .backgroundColor($r('app.color.alarm_bg'))
        .borderRadius(12);
      }

      Tabs({ index: this.currentTab }) {
        // 总览
        TabContent() {
          Scroll() {
            Column({ space: 12 }) {
              Row({ space: 10 }) {
                EnvGauge({
                  label: metricLabel(Metric.Temperature),
                  value: Math.round(this.env.temperature),
                  unit: metricUnit(Metric.Temperature),
                  warn: this.isWarn(Metric.Temperature),
                  alarm: this.alarmFor(Metric.Temperature)
                });
                EnvGauge({
                  label: metricLabel(Metric.Humidity),
                  value: Math.round(this.env.humidity),
                  unit: metricUnit(Metric.Humidity),
                  warn: this.isWarn(Metric.Humidity),
                  alarm: this.alarmFor(Metric.Humidity)
                });
              }
              Row({ space: 10 }) {
                EnvGauge({
                  label: metricLabel(Metric.Illumination),
                  value: Math.round(this.env.illumination),
                  unit: metricUnit(Metric.Illumination),
                  warn: this.isWarn(Metric.Illumination)
                });
                EnvGauge({
                  label: metricLabel(Metric.SoilMoisture),
                  value: Math.round(this.env.soilMoisture),
                  unit: metricUnit(Metric.SoilMoisture),
                  warn: this.isWarn(Metric.SoilMoisture),
                  alarm: this.alarmFor(Metric.SoilMoisture)
                });
              }
              Button('推进一次环境变化')
                .width('100%')
                .onClick(() => {
                  this.autoTick();
                });

              Column({ space: 4 }) {
                Text('最近运行记录')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_main'));
                if (this.logs.length === 0) {
                  Text('暂无运行记录，设备联动后将在此显示')
                    .fontSize(12)
                    .fontColor($r('app.color.text_sub'));
                } else {
                  ForEach(this.logs.slice(-5), (entry: LogEntry) => {
                    Row({ space: 8 }) {
                      Text(entry.time)
                        .fontSize(11)
                        .fontColor($r('app.color.text_sub'));
                      Text(entry.message)
                        .fontSize(12)
                        .fontColor($r('app.color.text_main'))
                        .layoutWeight(1);
                    }
                    .padding({ top: 6, bottom: 6 });
                  }, (entry: LogEntry) => entry.time + entry.message);
                }
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start);
            }
            .padding(16);
          }
          .scrollBar(BarState.Off);
        }
        .tabBar(this.tabItem('总览'));

        // 设备
        TabContent() {
          List({ space: 12 }) {
            ForEach(this.devices, (device: Device) => {
              ListItem() {
                DeviceCard({
                  device: device,
                  onToggle: (id: string, on: boolean) => this.handleToggleDevice(id, on),
                  onAutoChange: (id: string, auto: boolean) => this.handleAutoChange(id, auto)
                });
              };
            }, (device: Device) => device.id);
          }
          .width('100%')
          .height('100%')
          .padding(16)
          .scrollBar(BarState.Off);
        }
        .tabBar(this.tabItem('设备'));

        // 规则
        TabContent() {
          Column({ space: 12 }) {
            Row() {
              Button('新增规则')
                .onClick(() => {
                  this.openRuleEditor(null);
                });
            }
            .width('100%')
            .justifyContent(FlexAlign.End);
            List({ space: 12 }) {
              ForEach(this.rules, (rule: Rule) => {
                ListItem() {
                  RuleCard({
                    rule: rule,
                    deviceName: this.deviceName(rule.targetDeviceId),
                    onToggleEnable: (id: string, enabled: boolean) => this.handleToggleRule(id, enabled),
                    onEdit: (item: Rule) => this.openRuleEditor(item),
                    onDelete: (id: string) => this.handleDeleteRule(id)
                  });
                };
              }, (rule: Rule) => rule.id);
            }
            .width('100%')
            .height('100%')
            .layoutWeight(1)
            .scrollBar(BarState.Off);
          }
          .padding(16);
        }
        .tabBar(this.tabItem('规则'));

        // 记录
        TabContent() {
          Column({ space: 8 }) {
            Row() {
              Blank();
              if (this.logs.length > 0) {
                Button('清空全部')
                  .fontSize(12)
                  .height(28)
                  .fontColor($r('app.color.alarm'))
                  .backgroundColor(Color.Transparent)
                  .onClick(() => {
                    this.confirmClearLogs();
                  });
              }
            }
            .width('100%')
            .justifyContent(FlexAlign.End);
            List({ space: 8 }) {
              if (this.logs.length === 0) {
                ListItem() {
                  Text('暂无运行记录')
                    .fontSize(12)
                    .fontColor($r('app.color.text_sub'));
                };
              }
              ForEach(this.logs, (entry: LogEntry) => {
                ListItem() {
                  this.logEntry(entry);
                };
              }, (entry: LogEntry) => entry.id);
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Off);
          }
          .width('100%')
          .height('100%')
          .padding(16);
        }
        .tabBar(this.tabItem('记录'));
      }
      .layoutWeight(1)
      .barHeight(56);
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.start_window_background'));
  }
}
