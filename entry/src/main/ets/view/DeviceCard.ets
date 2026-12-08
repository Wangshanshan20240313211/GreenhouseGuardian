/**
 * 设备卡片：展示设备名称、说明与当前状态，提供手动开关与自动联动开关。
 */
import { Device } from '../model/GreenhouseModel';

@Component
export struct DeviceCard {
  @Prop device: Device;
  onToggle: (id: string, on: boolean) => void = () => {
  };
  onAutoChange: (id: string, auto: boolean) => void = () => {
  };

  build() {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        Text(this.device.name)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_main'));
        Text(this.device.desc)
          .fontSize(12)
          .fontColor($r('app.color.text_sub'));
        Text(this.device.auto ? '自动联动中' : '手动控制')
          .fontSize(11)
          .fontColor(this.device.auto ? $r('app.color.primary_green') : $r('app.color.text_sub'));
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start);

      Column({ space: 8 }) {
        Toggle({ type: ToggleType.Switch, isOn: this.device.on })
          .onChange((isOn: boolean) => {
            this.onToggle(this.device.id, isOn);
          });
        Row({ space: 6 }) {
          Text('自动')
            .fontSize(12)
            .fontColor($r('app.color.text_sub'));
          Toggle({ type: ToggleType.Switch, isOn: this.device.auto })
            .scale({ x: 0.8, y: 0.8 })
            .onChange((isOn: boolean) => {
              this.onAutoChange(this.device.id, isOn);
            });
        };
      }
    }
    .padding(14)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12);
  }
}
