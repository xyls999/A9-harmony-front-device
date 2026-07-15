import { AppUserAccount, AuthActionResult, AuthApi, UserLoginRecord } from '../api/authApi';
import { Http } from '../api/http';
import { AppCard } from '../components/AppCard';
import { AppColors } from '../theme/Colors';
import { AppSpace } from '../theme/Spacing';
import { AppFont } from '../theme/Typography';

@Component
export struct MinePage {
  @State user: AppUserAccount | null = null;
  @State loginRecords: UserLoginRecord[] = [];
  @State editingPassword: boolean = false;
  @State confirmingDelete: boolean = false;
  @State currentPassword: string = '';
  @State newPassword: string = '';
  @State confirmPassword: string = '';
  @State busy: boolean = false;
  @State actionMessage: string = '';
  @State actionError: boolean = false;
  @State checkingService: boolean = false;
  @StorageLink('isDarkTheme') isDarkTheme: boolean = true;
  @StorageLink('isOfflineMode') isOfflineMode: boolean = false;

  aboutToAppear(): void {
    if (this.isOfflineMode) return;
    this.user = AuthApi.getCurrentUser();
    this.loadLoginRecords();
  }

  private async retryService(): Promise<void> {
    this.checkingService = true;
    const available = await Http.checkService();
    Http.setOfflineMode(!available);
    this.checkingService = false;
    if (!available) this.showResult('仍未检测到远程服务，继续使用离线模式', true);
  }

  private async loadLoginRecords(): Promise<void> {
    this.loginRecords = await AuthApi.getLoginRecords();
  }

  private roleLabel(): string {
    if (this.user?.role === 'core') return '核心用户';
    if (this.user?.role === 'admin') return '设备管理员';
    return '访客用户';
  }

  private permissionText(): string {
    if (!this.user?.allowed) return '账号已停用';
    if (this.user.role === 'core' || this.user.role === 'admin') return '全部设备';
    if (this.user.allowedDevices.length === 0) return '未授权设备';
    return `${this.user.allowedDevices.length} 台设备`;
  }

  private async changePassword(): Promise<void> {
    if (!this.currentPassword || !this.newPassword || !this.confirmPassword) {
      this.showResult('请完整填写三个密码字段', true);
      return;
    }
    if (this.newPassword.length < 6 || this.newPassword.length > 128) {
      this.showResult('新密码长度需要为 6 至 128 位', true);
      return;
    }
    if (this.newPassword !== this.confirmPassword) {
      this.showResult('两次输入的新密码不一致', true);
      return;
    }
    this.busy = true;
    const result: AuthActionResult = await AuthApi.changePassword(this.currentPassword, this.newPassword);
    this.busy = false;
    this.showResult(result.message, !result.success);
    if (result.success) {
      this.currentPassword = '';
      this.newPassword = '';
      this.confirmPassword = '';
      this.editingPassword = false;
    }
  }

  private async deleteAccount(): Promise<void> {
    this.busy = true;
    const result = await AuthApi.deleteAccount();
    this.busy = false;
    if (!result.success) this.showResult(result.message, true);
  }

  private showResult(message: string, isError: boolean): void {
    this.actionMessage = message;
    this.actionError = isError;
  }

  @Builder
  dataRow(label: string, value: string, danger: boolean = false) {
    Row({ space: AppSpace.MD }) {
      Text(label).fontSize(AppFont.SIZE_BODY).fontColor(AppColors.textPrimary(this.isDarkTheme)).layoutWeight(1)
      Text(value).fontSize(AppFont.SIZE_FOOTNOTE).fontWeight(FontWeight.Bold)
        .fontColor(danger ? AppColors.DANGER : AppColors.textSecondary(this.isDarkTheme))
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
    }.width('100%').height(50).border({ width: { bottom: 1 }, color: AppColors.hairline(this.isDarkTheme) })
  }

  @Builder
  passwordEditor() {
    AppCard({ innerPadding: AppSpace.LG, clickable: false }) {
      Column({ space: AppSpace.MD }) {
        Row() {
          Text('修改密码').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme)).layoutWeight(1)
          SymbolGlyph($r('sys.symbol.xmark')).fontSize(18).fontColor([AppColors.textSecondary(this.isDarkTheme)])
            .accessibilityText('关闭修改密码')
            .onClick((): void => { this.editingPassword = false; })
        }.width('100%')
        TextInput({ text: this.currentPassword, placeholder: '当前密码' })
          .width('100%').height(48).type(InputType.Password).fontSize(AppFont.SIZE_BODY)
          .fontColor(AppColors.textPrimary(this.isDarkTheme)).placeholderColor(AppColors.textTertiary(this.isDarkTheme))
          .backgroundColor(AppColors.input(this.isDarkTheme)).border({ width: 1, color: AppColors.hairline(this.isDarkTheme) })
          .padding({ left: AppSpace.MD, right: AppSpace.MD })
          .onChange((value: string): void => { this.currentPassword = value; })
        TextInput({ text: this.newPassword, placeholder: '新密码（至少 6 位）' })
          .width('100%').height(48).type(InputType.Password).fontSize(AppFont.SIZE_BODY)
          .fontColor(AppColors.textPrimary(this.isDarkTheme)).placeholderColor(AppColors.textTertiary(this.isDarkTheme))
          .backgroundColor(AppColors.input(this.isDarkTheme)).border({ width: 1, color: AppColors.hairline(this.isDarkTheme) })
          .padding({ left: AppSpace.MD, right: AppSpace.MD })
          .onChange((value: string): void => { this.newPassword = value; })
        TextInput({ text: this.confirmPassword, placeholder: '再次输入新密码' })
          .width('100%').height(48).type(InputType.Password).fontSize(AppFont.SIZE_BODY)
          .fontColor(AppColors.textPrimary(this.isDarkTheme)).placeholderColor(AppColors.textTertiary(this.isDarkTheme))
          .backgroundColor(AppColors.input(this.isDarkTheme)).border({ width: 1, color: AppColors.hairline(this.isDarkTheme) })
          .padding({ left: AppSpace.MD, right: AppSpace.MD })
          .onChange((value: string): void => { this.confirmPassword = value; })
        Row({ space: AppSpace.SM }) {
          if (this.busy) LoadingProgress().width(19).height(19).color(AppColors.onPrimary(this.isDarkTheme))
          else SymbolGlyph($r('sys.symbol.checkmark')).fontSize(18).fontColor([AppColors.onPrimary(this.isDarkTheme)])
          Text(this.busy ? '正在更新' : '确认修改').fontSize(AppFont.SIZE_FOOTNOTE).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.onPrimary(this.isDarkTheme))
        }.width('100%').height(48).justifyContent(FlexAlign.Center)
          .backgroundColor(AppColors.primary(this.isDarkTheme)).enabled(!this.busy)
          .onClick((): void => { this.changePassword(); })
      }.width('100%').alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  deleteConfirmation() {
    AppCard({ innerPadding: AppSpace.LG, clickable: false }) {
      Column({ space: AppSpace.MD }) {
        Row({ space: AppSpace.MD }) {
          SymbolGlyph($r('sys.symbol.exclamationmark_triangle_fill')).fontSize(24).fontColor([AppColors.DANGER])
          Column({ space: 4 }) {
            Text('永久删除账号').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold).fontColor(AppColors.DANGER)
            Text('账号资料、权限和登录记录可能无法恢复。')
              .fontSize(AppFont.SIZE_FOOTNOTE).fontColor(AppColors.textSecondary(this.isDarkTheme))
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%')
        Row({ space: AppSpace.SM }) {
          Text('取消').layoutWeight(1).height(48).textAlign(TextAlign.Center).fontSize(AppFont.SIZE_FOOTNOTE)
            .fontWeight(FontWeight.Bold).fontColor(AppColors.textPrimary(this.isDarkTheme))
            .backgroundColor(AppColors.group(this.isDarkTheme))
            .onClick((): void => { this.confirmingDelete = false; })
          Text(this.busy ? '正在删除' : '确认删除').layoutWeight(1).height(48).textAlign(TextAlign.Center)
            .fontSize(AppFont.SIZE_FOOTNOTE).fontWeight(FontWeight.Bold).fontColor(AppColors.TEXT_INVERSE)
            .backgroundColor(AppColors.DANGER).enabled(!this.busy)
            .onClick((): void => { this.deleteAccount(); })
        }.width('100%')
      }.width('100%').alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  offlineAccount() {
    Scroll() {
      Column({ space: AppSpace.LG }) {
        Text('账号').fontSize(AppFont.SIZE_TITLE).fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary(this.isDarkTheme))
        AppCard({ innerPadding: AppSpace.LG, clickable: false }) {
          Column({ space: AppSpace.MD }) {
            SymbolGlyph($r('sys.symbol.exclamationmark_triangle_fill')).fontSize(30)
              .fontColor([AppColors.WARNING])
            Text('未检测到远程服务').fontSize(AppFont.SIZE_TITLE).fontWeight(FontWeight.Bold)
              .fontColor(AppColors.textPrimary(this.isDarkTheme))
            Text('当前仅展示本地离线设备，控制与账号功能暂不可用。')
              .fontSize(AppFont.SIZE_BODY).fontColor(AppColors.textSecondary(this.isDarkTheme))
              .textAlign(TextAlign.Center)
          }.width('100%').alignItems(HorizontalAlign.Center)
        }
        Row({ space: AppSpace.SM }) {
          if (this.checkingService) {
            LoadingProgress().width(19).height(19).color(AppColors.onPrimary(this.isDarkTheme))
          } else {
            SymbolGlyph($r('sys.symbol.arrow_clockwise')).fontSize(18)
              .fontColor([AppColors.onPrimary(this.isDarkTheme)])
          }
          Text(this.checkingService ? '正在检测' : '重新检测服务').fontSize(AppFont.SIZE_BODY)
            .fontWeight(FontWeight.Bold).fontColor(AppColors.onPrimary(this.isDarkTheme))
        }.width('100%').height(50).justifyContent(FlexAlign.Center)
          .backgroundColor(AppColors.primary(this.isDarkTheme)).enabled(!this.checkingService)
          .onClick((): void => { this.retryService(); })
        if (this.actionMessage) {
          Text(this.actionMessage).width('100%').fontSize(AppFont.SIZE_FOOTNOTE)
            .fontColor(AppColors.DANGER).textAlign(TextAlign.Center)
        }
      }.width('100%').padding({ left: AppSpace.PAGE_PADDING, right: AppSpace.PAGE_PADDING,
        top: AppSpace.PAGE_TOP, bottom: AppSpace.XL }).alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
  }

  build() {
    Stack() {
      if (this.isOfflineMode) {
        this.offlineAccount()
      } else {
        Scroll() {
        Column({ space: AppSpace.LG }) {
          Text('账号').fontSize(AppFont.SIZE_TITLE).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme))
          Text('账号信息').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme))
          AppCard({ innerPadding: AppSpace.BASE, clickable: false }) {
            Column() {
              this.dataRow('用户 ID', this.user?.id ?? '--')
              this.dataRow('昵称', this.user?.nickname ?? '--')
              this.dataRow('账号角色', this.roleLabel())
              this.dataRow('设备权限', this.permissionText(), !this.user?.allowed)
              if (this.user?.createdAt) this.dataRow('创建日期', this.user.createdAt)
              if (this.user?.updatedAt) this.dataRow('更新日期', this.user.updatedAt)
            }.width('100%')
          }

          Text('设备权限').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme))
          AppCard({ innerPadding: AppSpace.LG, clickable: false }) {
            if (this.user?.role === 'admin' || this.user?.role === 'core') {
              Row({ space: AppSpace.MD }) {
                SymbolGlyph($r('sys.symbol.checkmark_shield_fill')).fontSize(22).fontColor([AppColors.primary(this.isDarkTheme)])
                Text('可访问当前家庭下的全部设备').fontSize(AppFont.SIZE_BODY)
                  .fontColor(AppColors.textSecondary(this.isDarkTheme))
              }
            } else if ((this.user?.allowedDevices.length ?? 0) === 0) {
              Text('当前账号没有设备访问权限').fontSize(AppFont.SIZE_BODY).fontColor(AppColors.DANGER)
            } else {
              Column({ space: AppSpace.SM }) {
                ForEach(this.user?.allowedDevices ?? [], (deviceId: string, index: number) => {
                  Row({ space: AppSpace.MD }) {
                    Text(`${index + 1}`).width(28).fontSize(AppFont.SIZE_CAPTION).fontWeight(FontWeight.Bold)
                      .fontColor(AppColors.primary(this.isDarkTheme))
                    Text(deviceId).fontSize(AppFont.SIZE_BODY).fontColor(AppColors.textPrimary(this.isDarkTheme))
                  }.width('100%').height(36)
                }, (deviceId: string) => deviceId)
              }.width('100%')
            }
          }

          Text('登录记录').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme))
          if (this.loginRecords.length === 0) {
            AppCard({ innerPadding: AppSpace.LG, clickable: false }) {
              Text('暂无登录记录').fontSize(AppFont.SIZE_BODY).fontColor(AppColors.textSecondary(this.isDarkTheme))
            }
          } else {
            ForEach(this.loginRecords, (record: UserLoginRecord, index: number) => {
              Row({ space: AppSpace.MD }) {
                SymbolGlyph(record.success ? $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.xmark_circle_fill'))
                  .fontSize(20).fontColor([record.success ? AppColors.primary(this.isDarkTheme) : AppColors.DANGER])
                Column({ space: 3 }) {
                  Text(record.loginAt || '未知时间').fontSize(AppFont.SIZE_BODY).fontWeight(FontWeight.Bold)
                    .fontColor(AppColors.textPrimary(this.isDarkTheme))
                  Text(`${record.ip} · ${record.userAgent}`).fontSize(AppFont.SIZE_CAPTION)
                    .fontColor(AppColors.textTertiary(this.isDarkTheme)).maxLines(1)
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              }.width('100%').padding(AppSpace.MD).backgroundColor(AppColors.card(this.isDarkTheme))
                .border({ width: { bottom: 1 }, color: AppColors.hairline(this.isDarkTheme) })
            }, (record: UserLoginRecord) => record.id)
          }

          Text('安全').fontSize(AppFont.SIZE_BODY_LG).fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary(this.isDarkTheme))
          if (this.editingPassword) this.passwordEditor()
          if (this.confirmingDelete) this.deleteConfirmation()
          if (!this.editingPassword && !this.confirmingDelete) {
            Column({ space: AppSpace.SM }) {
              Row({ space: AppSpace.MD }) {
                SymbolGlyph($r('sys.symbol.lock')).fontSize(20).fontColor([AppColors.primary(this.isDarkTheme)])
                Text('修改密码').fontSize(AppFont.SIZE_BODY).fontWeight(FontWeight.Bold)
                  .fontColor(AppColors.textPrimary(this.isDarkTheme)).layoutWeight(1)
                SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([AppColors.textTertiary(this.isDarkTheme)])
              }.width('100%').height(52).padding({ left: AppSpace.MD, right: AppSpace.MD })
                .backgroundColor(AppColors.card(this.isDarkTheme)).border({ width: 1, color: AppColors.hairline(this.isDarkTheme) })
                .onClick((): void => { this.editingPassword = true; this.actionMessage = ''; })
              Row({ space: AppSpace.MD }) {
                SymbolGlyph($r('sys.symbol.arrow_right')).fontSize(20)
                  .fontColor([AppColors.textSecondary(this.isDarkTheme)])
                Text('退出登录').fontSize(AppFont.SIZE_BODY).fontWeight(FontWeight.Bold)
                  .fontColor(AppColors.textPrimary(this.isDarkTheme)).layoutWeight(1)
              }.width('100%').height(52).padding({ left: AppSpace.MD, right: AppSpace.MD })
                .backgroundColor(AppColors.card(this.isDarkTheme)).border({ width: 1, color: AppColors.hairline(this.isDarkTheme) })
                .onClick((): void => { AuthApi.logout(); })
              Row({ space: AppSpace.MD }) {
                SymbolGlyph($r('sys.symbol.trash_fill')).fontSize(20).fontColor([AppColors.DANGER])
                Text('删除账号').fontSize(AppFont.SIZE_BODY).fontWeight(FontWeight.Bold)
                  .fontColor(AppColors.DANGER).layoutWeight(1)
              }.width('100%').height(52).padding({ left: AppSpace.MD, right: AppSpace.MD })
                .backgroundColor(AppColors.card(this.isDarkTheme)).border({ width: 1, color: AppColors.DANGER })
                .onClick((): void => { this.confirmingDelete = true; this.actionMessage = ''; })
            }.width('100%')
          }

          if (this.actionMessage) {
            Row({ space: AppSpace.SM }) {
              SymbolGlyph(this.actionError ? $r('sys.symbol.exclamationmark_circle_fill') : $r('sys.symbol.checkmark_circle_fill'))
                .fontSize(18).fontColor([this.actionError ? AppColors.DANGER : AppColors.primary(this.isDarkTheme)])
              Text(this.actionMessage).fontSize(AppFont.SIZE_FOOTNOTE)
                .fontColor(this.actionError ? AppColors.DANGER : AppColors.textSecondary(this.isDarkTheme))
            }.width('100%').padding(AppSpace.MD)
          }
        }.width('100%').padding({ left: AppSpace.PAGE_PADDING, right: AppSpace.PAGE_PADDING,
          top: AppSpace.PAGE_TOP, bottom: AppSpace.XL }).alignItems(HorizontalAlign.Start)
        }.width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
      }
    }.width('100%').height('100%').backgroundColor(AppColors.page(this.isDarkTheme))
  }
}
