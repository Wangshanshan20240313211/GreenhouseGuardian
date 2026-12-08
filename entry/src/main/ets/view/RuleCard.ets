/**
 * 规则卡片：展示规则条件、目标设备与动作，提供启用开关、编辑与删除操作。
 */
import {
  Rule,
  SwitchAction,
  metricLabel,
  metricUnit
} from '../model/GreenhouseModel';

@Component
export struct RuleCard {
  @Prop rule: Rule;
  @Prop deviceName: string;
  onToggleEnable: (id: string, enabled: boolean) => void = () => {
  };
  onEdit: (rule: Rule) => void = () => {
  };
  onDelete: (id: string) => void = () => {
  };

  private conditionText(): string {
    const actionText = this.rule.action === SwitchAction.TurnOn ? '开启' : '关闭';
    return `${metricLabel(this.rule.metric)} ${this.rule.operator} ${this.rule.threshold} ` +
      `${metricUnit(this.rule.metric)} → ${this.deviceName} ${actionText}`;
  }

  build() {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text(this.rule.name)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_main'));
          Text(this.conditionText())
            .fontSize(12)
            .fontColor($r('app.color.text_sub'));
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start);
        Toggle({ type: ToggleType.Switch, isOn: this.rule.enabled })
          .onChange((isOn: boolean) => {
            this.onToggleEnable(this.rule.id, isOn);
          });
      }
      Row({ space: 10 }) {
        Button('编辑')
          .fontSize(12)
          .height(28)
          .onClick(() => {
            this.onEdit(this.rule);
          });
        Button('删除')
          .fontSize(12)
          .height(28)
          .fontColor($r('app.color.warn'))
          .onClick(() => {
            this.onDelete(this.rule.id);
          });
      }
      .justifyContent(FlexAlign.End);
    }
    .padding(14)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12);
  }
}
