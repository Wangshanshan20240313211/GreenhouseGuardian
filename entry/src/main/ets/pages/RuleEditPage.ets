/**
 * 规则新增 / 编辑页
 * 通过路由参数 ruleId 区分：有则编辑已有规则，无则新增规则。
 */
import { router } from '@kit.ArkUI';
import {
  CompareOp,
  Device,
  Metric,
  Rule,
  SwitchAction,
  metricLabel,
  metricRange
} from '../model/GreenhouseModel';
import { GreenhouseController } from '../service/GreenhouseController';
import { GreenhouseStore } from '../service/GreenhouseStore';

@Entry
@Component
struct RuleEditPage {
  private metricOptions: Metric[] = [
    Metric.Temperature,
    Metric.Humidity,
    Metric.Illumination,
    Metric.SoilMoisture
  ];
  private operatorOptions: CompareOp[] = [CompareOp.Greater, CompareOp.Less];
  private actionOptions: SwitchAction[] = [SwitchAction.TurnOn, SwitchAction.TurnOff];

  @State editingId: string = '';
  @State name: string = '';
  @State metric: Metric = Metric.Temperature;
  @State operator: CompareOp = CompareOp.Greater;
  @State threshold: number = 30;
  @State targetDeviceId: string = '';
  @State action: SwitchAction = SwitchAction.TurnOn;
  @State ruleEnabled: boolean = true;
  @State devices: Device[] = [];

  aboutToAppear(): void {
    const store = GreenhouseStore.getInstance();
    this.devices = store.getSnapshot().devices.map((d: Device): Device => {
      return { id: d.id, name: d.name, type: d.type, on: d.on, auto: d.auto, desc: d.desc };
    });
    if (this.devices.length > 0 && this.targetDeviceId === '') {
      this.targetDeviceId = this.devices[0].id;
    }

    const params = router.getParams() as Record<string, string>;
    const ruleId = params && params.ruleId ? params.ruleId : '';
    if (ruleId !== '') {
      const rule = store.getSnapshot().rules.find((r: Rule) => r.id === ruleId);
      if (rule) {
        this.editingId = rule.id;
        this.name = rule.name;
        this.metric = rule.metric;
        this.operator = rule.operator;
        this.threshold = rule.threshold;
        this.targetDeviceId = rule.targetDeviceId;
        this.action = rule.action;
        this.ruleEnabled = rule.enabled;
      }
    }
  }

  private thresholdMax(): number {
    return metricRange(this.metric)[1];
  }

  private saveRule(): void {
    if (this.name.trim() === '' || this.targetDeviceId === '') {
      return;
    }
    const store = GreenhouseStore.getInstance();
    const rule: Rule = {
      id: this.editingId !== '' ? this.editingId : `rule_${Date.now()}`,
      name: this.name.trim(),
      metric: this.metric,
      operator: this.operator,
      threshold: Math.round(this.threshold),
      targetDeviceId: this.targetDeviceId,
      action: this.action,
      enabled: this.ruleEnabled
    };
    GreenhouseController.upsertRule(store.getSnapshot(), rule);
    store.persist();
    router.back();
  }

  @Builder
  formLabel(text: string) {
    Text(text)
      .fontSize(13)
      .fontColor($r('app.color.text_sub'));
  }

  build() {
    Column({ space: 16 }) {
      Row() {
        Text(this.editingId === '' ? '新增规则' : '编辑规则')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_main'));
      }
      .width('100%')
      .padding({ top: 12 });

      Column({ space: 6 }) {
        this.formLabel('规则名称');
        TextInput({ text: this.name, placeholder: '例如：高温通风' })
          .onChange((value: string) => {
            this.name = value;
          });
      }
      .alignItems(HorizontalAlign.Start);

      Column({ space: 6 }) {
        this.formLabel('触发指标');
        Select(this.metricOptions.map((m: Metric): SelectOption => ({ value: metricLabel(m) })))
          .selected(this.metricOptions.indexOf(this.metric))
          .onSelect((index: number) => {
            this.metric = this.metricOptions[index];
          });
      }
      .alignItems(HorizontalAlign.Start);

      Row({ space: 16 }) {
        Column({ space: 6 }) {
          this.formLabel('条件');
          Select(this.operatorOptions.map((op: CompareOp): SelectOption => ({ value: String(op) })))
            .selected(this.operatorOptions.indexOf(this.operator))
            .onSelect((index: number) => {
              this.operator = this.operatorOptions[index];
            });
        }
        .alignItems(HorizontalAlign.Start);

        Column({ space: 6 }) {
          this.formLabel('动作');
          Select(this.actionOptions.map((a: SwitchAction): SelectOption => ({
            value: a === SwitchAction.TurnOn ? '开启' : '关闭'
          })))
            .selected(this.actionOptions.indexOf(this.action))
            .onSelect((index: number) => {
              this.action = this.actionOptions[index];
            });
        }
        .alignItems(HorizontalAlign.Start);
      }
      .width('100%');

      Column({ space: 6 }) {
        Row() {
          Text(`阈值：${Math.round(this.threshold)}`)
            .fontSize(13)
            .fontColor($r('app.color.text_main'));
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween);
        Slider({
          min: 0,
          max: this.thresholdMax(),
          value: this.threshold,
          step: 1
        })
          .onChange((value: number) => {
            this.threshold = value;
          });
      }
      .alignItems(HorizontalAlign.Start);

      Column({ space: 6 }) {
        this.formLabel('目标设备');
        Select(this.devices.map((d: Device): SelectOption => ({ value: d.name })))
          .selected(this.devices.findIndex((d: Device) => d.id === this.targetDeviceId))
          .onSelect((index: number) => {
            this.targetDeviceId = this.devices[index].id;
          });
      }
      .alignItems(HorizontalAlign.Start);

      Row({ space: 8 }) {
        Text('启用该规则')
          .fontSize(13)
          .fontColor($r('app.color.text_main'));
        Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
          .onChange((isOn: boolean) => {
            this.ruleEnabled = isOn;
          });
      }
      .width('100%')
      .justifyContent(FlexAlign.Start);

      Row({ space: 12 }) {
        Button('保存')
          .layoutWeight(1)
          .onClick(() => {
            this.saveRule();
          });
        Button('取消')
          .layoutWeight(1)
          .onClick(() => {
            router.back();
          });
      }
      .width('100%');
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor($r('app.color.start_window_background'));
  }
}
