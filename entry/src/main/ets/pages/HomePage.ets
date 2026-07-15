import { DeviceApi } from '../api/deviceApi';
import { V5Api } from '../api/v5Api';
import { AreaStatus, ControlParams, Device, DeviceType, Stats } from '../api/types';
import { AppColors } from '../theme/Colors';
import { AppSpace } from '../theme/Spacing';
import { AppFont } from '../theme/Typography';
import { GeometricBackdrop } from '../components/GeometricBackdrop';

interface AreaDefinition { key: string; name: string; }

@Component
export struct HomePage {
  @State devices: Device[] = DeviceApi.getInventory();
  @State stats: Stats | null = null;
  @State busyDeviceId: string = '';
  @StorageLink('isDarkTheme') isDarkTheme: boolean = true;
  private readonly areas: AreaDefinition[] = [
    { key: 'living_room', name: '客厅' },
    { key: 'kitchen', name: '厨房' },
    { key: 'bathroom', name: '卫生间' },
    { key: 'bedroom', name: '卧室' }
  ];
  private readonly rooms: string[] = ['客厅', '厨房', '卫生间', '卧室'];

  aboutToAppear(): void { this.load(); }
  async load(): Promise<void> {
    this.devices = await DeviceApi.getDevices();
    this.stats = await V5Api.getStats();
  }
  private devicesInRoom(room: string): Device[] { return this.devices.filter((device: Device) => device.room === room); }
  private areaStatus(key: string): AreaStatus | undefined { return this.stats?.area_connectivity[key]; }
  private statusText(device: Device): string {
    if (!device.online) return '设备离线';
    if (device.type === DeviceType.CURTAIN) return `位置 ${device.primaryValue ?? 0}%`;
    if (device.type === DeviceType.FAN) return device.isOn ? `运行 ${device.primaryValue ?? 0}%` : '已停止';
    if (device.type === DeviceType.DOOR) return device.isOn ? '已打开' : '已关闭';
    if (device.type === DeviceType.ALARM) return device.isOn ? '报警中' : '待命';
    if (device.type === DeviceType.LIGHT && device.isOn) return `亮度 ${device.primaryValue ?? 0}%`;
    return device.isOn ? '已开启' : '已关闭';
  }

  async toggle(device: Device): Promise<void> {
    if (!device.online || this.busyDeviceId.length > 0) return;
    this.busyDeviceId = device.id;
    let success: boolean = false;
    if (device.type === DeviceType.DOOR) success = await DeviceApi.door(device.isOn ? 'close' : 'open');
    else success = await DeviceApi.toggle(device.id, !device.isOn);
    if (success) await this.load();
    this.busyDeviceId = '';
  }
  async control(device: Device, action: string, value?: number): Promise<void> {
    if (!device.online || this.busyDeviceId.length > 0) return;
    this.busyDeviceId = device.id;
    const params: ControlParams = {};
    if (value !== undefined) params.value = value;
    if (await DeviceApi.control(device.id, action, params)) await this.load();
    this.busyDeviceId = '';
  }

  @Builder
  areaItem(area: AreaDefinition) {
    Row({ space: AppSpace.MD }) {
      Text(area.name).fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary(this.isDarkTheme)).layoutWeight(1)
      Circle({ width: 8, height: 8 })
        .fill(this.areaStatus(area.key)?.online ? AppColors.ONLINE : AppColors.OFFLINE)
      Text(this.areaStatus(area.key)?.online ? '在线' : '离线')
        .fontSize(AppFont.SIZE_FOOTNOTE)
        .fontColor(this.areaStatus(area.key)?.online ? AppColors.textSecondary(this.isDarkTheme) : AppColors.OFFLINE)
    }
    .height(72)
    .padding({ left: AppSpace.BASE, right: AppSpace.BASE })
    .backgroundColor(AppColors.card(this.isDarkTheme))
    .border({ width: 1, color: AppColors.hairline(this.isDarkTheme) })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  compactButton(label: string, enabled: boolean, selected: boolean, action: () => void) {
    Button(label)
      .height(36)
      .fontSize(AppFont.SIZE_FOOTNOTE)
      .fontWeight(FontWeight.Bold)
      .fontColor(selected && enabled ? AppColors.onPrimary(this.isDarkTheme) : AppColors.textSecondary(this.isDarkTheme))
      .backgroundColor(selected && enabled ? AppColors.primary(this.isDarkTheme) : AppColors.group(this.isDarkTheme))
      .border({ width: 1, color: selected ? AppColors.primary(this.isDarkTheme) : AppColors.hairline(this.isDarkTheme) })
      .borderRadius(AppSpace.RADIUS_SM)
      .enabled(enabled)
      .opacity(enabled ? 1 : 0.42)
      .onClick(action)
  }

  @Builder
  deviceControl(device: Device) {
    if (device.type === DeviceType.FAN) {
      Row({ space: AppSpace.XS }) {
        this.compactButton('反转', device.online, device.mode === 'reverse', (): void => { this.control(device, 'reverse', device.primaryValue ?? 60); })
        this.compactButton('停止', device.online, !device.isOn, (): void => { this.control(device, 'stop'); })
        this.compactButton('正转', device.online, device.isOn && device.mode !== 'reverse', (): void => { this.control(device, 'forward', device.primaryValue ?? 60); })
      }
    } else if (device.type === DeviceType.CURTAIN) {
      Row({ space: AppSpace.XS }) {
        this.compactButton('关闭', device.online, device.primaryValue === 0, (): void => { this.control(device, 'position', 0); })
        this.compactButton('停止', device.online, false, (): void => { this.control(device, 'stop'); })
        this.compactButton('打开', device.online, device.primaryValue === 100, (): void => { this.control(device, 'position', 100); })
      }
    } else if (device.type === DeviceType.DOOR) {
      this.compactButton(device.isOn ? '关闭' : '打开', device.online, device.isOn, (): void => { this.toggle(device); })
    } else {
      Toggle({ type: ToggleType.Switch, isOn: device.online && device.isOn })
        .selectedColor(AppColors.primary(this.isDarkTheme))
        .enabled(device.online && this.busyDeviceId.length === 0)
        .opacity(device.online ? 1 : 0.4)
        .onChange((): void => { this.toggle(device); })
    }
  }

  @Builder
  deviceRow(device: Device, isLast: boolean) {
    Column() {
      Row({ space: AppSpace.MD }) {
        Stack() {
          Column().width(38).height(38).border({ width: 1, color: device.online ? AppColors.primary(this.isDarkTheme) : AppColors.OFFLINE })
          SymbolGlyph(device.icon).fontSize(20).fontColor([device.online ? AppColors.primary(this.isDarkTheme) : AppColors.OFFLINE])
        }.width(40).height(40).alignContent(Alignment.Center)
        Column({ space: 3 }) {
          Row({ space: 6 }) {
            Text(device.name).fontSize(AppFont.SIZE_BODY).fontWeight(FontWeight.Bold).fontColor(AppColors.textPrimary(this.isDarkTheme))
          }
          Text(this.busyDeviceId === device.id ? '正在执行...' : this.statusText(device))
            .fontSize(AppFont.SIZE_FOOTNOTE)
            .fontColor(device.online ? AppColors.textTertiary(this.isDarkTheme) : AppColors.OFFLINE)
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        if (device.type !== DeviceType.FAN && device.type !== DeviceType.CURTAIN) {
          this.deviceControl(device)
        }
      }.width('100%').height(64).alignItems(VerticalAlign.Center)
      if (device.type === DeviceType.FAN || device.type === DeviceType.CURTAIN) {
        Row() {
          Blank().width(52)
          this.deviceControl(device)
        }.width('100%').padding({ bottom: AppSpace.MD })
      }
      if (!isLast) Divider().strokeWidth(1).color(AppColors.hairline(this.isDarkTheme)).margin({ left: 52 })
    }.width('100%')
  }

  build() {
    Stack() {
      GeometricBackdrop()
      Scroll() {
      Column({ space: AppSpace.LG }) {
          Text('区域').fontSize(AppFont.SIZE_TITLE).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme)).width('100%')
          Grid() {
            ForEach(this.areas, (area: AreaDefinition) => { GridItem() { this.areaItem(area) } }, (area: AreaDefinition) => area.key)
          }.columnsTemplate('1fr 1fr').columnsGap(AppSpace.SM).rowsGap(AppSpace.SM).width('100%')

          Text('设备').fontSize(AppFont.SIZE_TITLE).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme)).width('100%')
          ForEach(this.rooms, (room: string, roomIndex: number) => {
            Column({ space: AppSpace.SM }) {
              Text(room).fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
                .fontColor(AppColors.textSecondary(this.isDarkTheme)).width('100%')
              Column() {
                ForEach(this.devicesInRoom(room), (device: Device, index: number) => {
                  this.deviceRow(device, index === this.devicesInRoom(room).length - 1)
                }, (device: Device) => device.id)
              }.width('100%').padding({ left: AppSpace.BASE, right: AppSpace.BASE })
                .backgroundColor(AppColors.card(this.isDarkTheme))
                .border({ width: 1, color: AppColors.hairline(this.isDarkTheme) })
            }.width('100%').alignItems(HorizontalAlign.Start)
          }, (room: string) => room)
      }
      .width('100%')
      .padding({ left: AppSpace.PAGE_PADDING, right: AppSpace.PAGE_PADDING, top: AppSpace.XL, bottom: AppSpace.XL })
      .alignItems(HorizontalAlign.Start)
      }.width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
    }.width('100%').height('100%').backgroundColor(AppColors.page(this.isDarkTheme))
  }
}
