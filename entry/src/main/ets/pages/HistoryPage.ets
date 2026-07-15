import { V5Api } from '../api/v5Api';
import { OperationRecord, Stats } from '../api/types';
import { AppCard } from '../components/AppCard';
import { AppColors } from '../theme/Colors';
import { AppSpace } from '../theme/Spacing';
import { AppFont } from '../theme/Typography';

@Component
export struct HistoryPage {
  @State stats: Stats | null = null;
  @State operations: OperationRecord[] = [];
  @State activeSection: number = 0;
  @State pressedSection: number = -1;
  @StorageLink('isDarkTheme') isDarkTheme: boolean = true;
  private readonly lightIds: string[] = ['light_01', 'light_05', 'light_02', 'light_04', 'light_03'];
  aboutToAppear(): void { this.load(); }
  async load(): Promise<void> { this.stats = await V5Api.getStats(); this.operations = await V5Api.getOperations(); }
  private show(value: number | null | undefined, suffix: string = ''): string { return value === null || value === undefined ? '--' : `${value}${suffix}`; }

  @Builder
  metric(code: string, title: string, value: string, subtitle: string, alert: boolean = false) {
    Column({ space: 8 }) {
      Row() { Row().width(18).height(3).borderRadius(2).backgroundColor(alert ? AppColors.DANGER : AppColors.primary(this.isDarkTheme)).layoutWeight(1); Circle({ width: 6, height: 6 }).fill(alert ? AppColors.DANGER : AppColors.ONLINE) }.width('100%')
      Text(value).fontSize(AppFont.SIZE_TITLE).fontWeight(FontWeight.Bold).fontColor(alert ? AppColors.DANGER : AppColors.textPrimary(this.isDarkTheme)).width('100%')
      Text(title).fontSize(AppFont.SIZE_FOOTNOTE).fontWeight(FontWeight.Bold).fontColor(AppColors.textSecondary(this.isDarkTheme)).width('100%')
      Text(subtitle).fontSize(9).fontColor(AppColors.textTertiary(this.isDarkTheme)).width('100%')
    }.height(126).padding(AppSpace.MD).backgroundColor(AppColors.card(this.isDarkTheme)).border({ width: 1, color: alert ? AppColors.DANGER : AppColors.hairline(this.isDarkTheme) }).alignItems(HorizontalAlign.Start)
  }

  @Builder
  sectionSelector(index: number, label: string, icon: Resource) {
    Stack({ alignContent: Alignment.BottomStart }) {
      Row({ space: 8 }) {
        SymbolGlyph(icon).fontSize(18)
          .fontColor([this.activeSection === index ? AppColors.onPrimary(this.isDarkTheme) : AppColors.primary(this.isDarkTheme)])
        Text(label).fontSize(AppFont.SIZE_FOOTNOTE).fontFamily('HarmonyOS Sans SC')
          .fontWeight(FontWeight.Bold)
          .fontColor(this.activeSection === index ? AppColors.onPrimary(this.isDarkTheme) : AppColors.textPrimary(this.isDarkTheme))
      }.width('100%').height(52).justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
      Column().width(this.activeSection === index ? '100%' : 22).height(4)
        .backgroundColor(this.activeSection === index ? AppColors.onPrimary(this.isDarkTheme) : AppColors.primary(this.isDarkTheme))
        .animation({ duration: 220, curve: Curve.EaseOut })
    }.layoutWeight(1).height(56)
      .backgroundColor(this.activeSection === index ? AppColors.primary(this.isDarkTheme) : AppColors.card(this.isDarkTheme))
      .border({ width: 1, color: this.activeSection === index ? AppColors.primary(this.isDarkTheme) : AppColors.hairline(this.isDarkTheme) })
      .opacity(this.pressedSection === index ? 0.7 : 1)
      .scale({ x: this.pressedSection === index ? 0.96 : 1, y: this.pressedSection === index ? 0.96 : 1 })
      .animation({ duration: 140, curve: Curve.EaseOut })
      .onTouch((event: TouchEvent): void => {
        this.pressedSection = event.type === TouchType.Down ? index : -1;
      })
      .onClick((): void => { this.activeSection = index; })
  }

  build() {
    Scroll() {
        Column({ space: AppSpace.LG }) {
          Text('记录').fontSize(AppFont.SIZE_TITLE).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme))
          Row({ space: 6 }) {
            this.sectionSelector(0, '环境', $r('sys.symbol.thermometer'))
            this.sectionSelector(1, '灯光', $r('sys.symbol.lightbulb_fill'))
            this.sectionSelector(2, '记录', $r('sys.symbol.clock_fill'))
          }.width('100%')

          if (this.activeSection === 0) {
            Text('环境').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
              .fontColor(AppColors.textPrimary(this.isDarkTheme))
            Grid() {
              GridItem() { this.metric('', '客厅温度', this.show(this.stats?.living_temperature.value, '°C'), '阈值 28°C', this.stats?.living_temperature.is_alert) }
              GridItem() { this.metric('', '客厅湿度', this.show(this.stats?.living_humidity.value, '%'), '阈值 70%', this.stats?.living_humidity.is_alert) }
              GridItem() { this.metric('', '厨房烟雾', this.stats?.kitchen_smoke.online ? (this.stats.kitchen_smoke.smoke_alarm ? '报警' : '正常') : '--', '烟雾传感器', this.stats?.kitchen_smoke.smoke_alarm === true) }
              GridItem() { this.metric('', '厨房热敏', this.show(this.stats?.kitchen_thermal.thermal_mv, 'mV'), '阈值 1400mV', this.stats?.kitchen_thermal.temp_alarm === true) }
              GridItem() { this.metric('', '卫生间风扇', this.stats?.bathroom_fan.online ? `${this.stats.bathroom_fan.motor_speed ?? 0}%` : '--', this.stats?.bathroom_fan.motor_running ? '运行中' : '已停止') }
              GridItem() { this.metric('', '卧室窗帘', this.show(this.stats?.bedroom_curtain.position, '%'), this.stats?.bedroom_curtain.moving ? '移动中' : '已定位') }
            }.columnsTemplate('1fr 1fr').columnsGap(AppSpace.SM).rowsGap(AppSpace.SM).width('100%')
          } else if (this.activeSection === 1) {
            Text('灯光').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
              .fontColor(AppColors.textPrimary(this.isDarkTheme))
            AppCard({ innerPadding: AppSpace.BASE, clickable: false }) {
              Column({ space: AppSpace.MD }) {
                ForEach(this.lightIds, (key: string) => {
                  Column({ space: 6 }) {
                    Row() {
                      Text(this.stats?.all_lights[key]?.name ?? key).fontSize(AppFont.SIZE_FOOTNOTE).fontWeight(FontWeight.Bold).fontColor(AppColors.textSecondary(this.isDarkTheme)).layoutWeight(1)
                      Text(this.stats?.all_lights[key]?.online ? this.show(this.stats?.all_lights[key]?.brightness, '%') : '离线').fontSize(AppFont.SIZE_CAPTION).fontColor(this.stats?.all_lights[key]?.online ? AppColors.primary(this.isDarkTheme) : AppColors.OFFLINE)
                    }.width('100%')
                    Progress({ value: this.stats?.all_lights[key]?.brightness ?? 0, total: 100, type: ProgressType.Linear })
                      .width('100%').height(5).color(AppColors.primary(this.isDarkTheme))
                      .backgroundColor(AppColors.group(this.isDarkTheme)).style({ strokeWidth: 5 })
                  }.width('100%').alignItems(HorizontalAlign.Start)
                }, (key: string) => key)
              }.width('100%')
            }
          } else {
            Text('操作').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
              .fontColor(AppColors.textPrimary(this.isDarkTheme))
            if (this.operations.length === 0) {
              AppCard({ innerPadding: AppSpace.LG, clickable: false }) { Text('暂无操作记录').fontSize(AppFont.SIZE_FOOTNOTE).fontColor(AppColors.textSecondary(this.isDarkTheme)) }
            }
            ForEach(this.operations, (item: OperationRecord, index: number) => {
              Row({ space: AppSpace.MD }) {
                Text(`${index + 1}`).width(30).fontSize(AppFont.SIZE_BODY).fontWeight(FontWeight.Bold).fontColor(item.success ? AppColors.primary(this.isDarkTheme) : AppColors.DANGER)
                Column({ space: 4 }) { Text(`${item.deviceName} · ${item.action}`).fontSize(AppFont.SIZE_BODY).fontWeight(FontWeight.Bold).fontColor(AppColors.textPrimary(this.isDarkTheme)); Text(item.message).fontSize(AppFont.SIZE_CAPTION).fontColor(AppColors.textTertiary(this.isDarkTheme)) }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                Text(item.success ? '完成' : '失败').fontSize(AppFont.SIZE_CAPTION).fontWeight(FontWeight.Bold).fontColor(item.success ? AppColors.primary(this.isDarkTheme) : AppColors.DANGER)
              }.width('100%').padding({ left: AppSpace.MD, right: AppSpace.MD, top: AppSpace.MD, bottom: AppSpace.MD }).backgroundColor(AppColors.card(this.isDarkTheme)).border({ width: { bottom: 1 }, color: AppColors.hairline(this.isDarkTheme) })
            }, (item: OperationRecord) => item.id)
          }
        }
        .width('100%').padding({ left: AppSpace.PAGE_PADDING, right: AppSpace.PAGE_PADDING, top: AppSpace.PAGE_TOP, bottom: AppSpace.XL }).alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
      .backgroundColor(AppColors.page(this.isDarkTheme))
  }
}
