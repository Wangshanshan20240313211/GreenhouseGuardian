/**
 * 环境指标卡片：展示单项环境指标的名称、数值与单位，超阈值时高亮提示。
 */
@Component
export struct EnvGauge {
  @Prop label: string;
  @Prop value: number;
  @Prop unit: string;
  @Prop warn: boolean;
  @Prop alarm: boolean = false;

  build() {
    Column({ space: 6 }) {
      Text(this.label)
        .fontSize(13)
        .fontColor($r('app.color.text_sub'));
      Text(`${this.value}${this.unit}`)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.alarm ? $r('app.color.alarm') : (this.warn ? $r('app.color.warn') : $r('app.color.text_main')));
    }
    .layoutWeight(1)
    .padding(12)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
    .alignItems(HorizontalAlign.Start);
  }
}
