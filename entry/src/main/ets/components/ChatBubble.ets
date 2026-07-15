import { ChatMessage, ChatRole } from '../api/types';
import { AppColors } from '../theme/Colors';
import { AppSpace } from '../theme/Spacing';
import { AppFont } from '../theme/Typography';

@Component
export struct ChatBubble {
  @Prop message: ChatMessage;
  @State appeared: boolean = false;
  @StorageLink('isDarkTheme') isDarkTheme: boolean = true;

  aboutToAppear(): void {
    setTimeout((): void => { this.appeared = true; }, 20);
  }

  @Builder
  assistantBubble() {
    Column({ space: AppSpace.SM }) {
      Row({ space: AppSpace.SM }) {
        Column().width(28).height(2).backgroundColor(AppColors.primary(this.isDarkTheme))
        Column().width(6).height(6).border({ width: 1, color: AppColors.primary(this.isDarkTheme) })
          .rotate({ angle: 45 })
      }.width('100%').alignItems(VerticalAlign.Center)

      Text(this.message.content)
        .fontSize(AppFont.SIZE_BODY)
        .fontFamily('HarmonyOS Sans SC')
        .fontColor(AppColors.textPrimary(this.isDarkTheme))
        .lineHeight(23)
        .width('100%')

      Row() {
        Column().layoutWeight(1).height(1).backgroundColor(AppColors.grid(this.isDarkTheme))
        Column().width(7).height(7).border({ width: 1, color: AppColors.primary(this.isDarkTheme) })
          .rotate({ angle: 45 })
      }.width('100%').alignItems(VerticalAlign.Bottom)
    }
    .width('84%')
    .padding({ left: 14, right: 12, top: 11, bottom: 9 })
    .backgroundColor(AppColors.card(this.isDarkTheme))
    .border({ width: { left: 3, top: 1, right: 1, bottom: 1 }, color: AppColors.primary(this.isDarkTheme) })
    .borderRadius(AppSpace.XS)
  }

  @Builder
  userBubble() {
    Column({ space: AppSpace.SM }) {
      Text(this.message.content)
        .fontSize(AppFont.SIZE_BODY)
        .fontFamily('HarmonyOS Sans SC')
        .fontColor(AppColors.onPrimary(this.isDarkTheme))
        .lineHeight(23)
        .width('100%')
      Row() {
        Column().layoutWeight(1).height(1).backgroundColor(AppColors.onPrimary(this.isDarkTheme))
        Column().width(7).height(7).backgroundColor(AppColors.onPrimary(this.isDarkTheme)).rotate({ angle: 45 })
      }.width('100%').alignItems(VerticalAlign.Bottom).opacity(0.56)
    }
    .width('76%')
    .padding({ left: 14, right: 12, top: 11, bottom: 9 })
    .backgroundColor(AppColors.primary(this.isDarkTheme))
    .border({ width: { left: 1, top: 1, right: 3, bottom: 1 }, color: AppColors.primary(this.isDarkTheme) })
    .borderRadius(AppSpace.XS)
  }

  build() {
    Row() {
      if (this.message.role === ChatRole.USER) {
        Blank()
        this.userBubble()
      } else {
        this.assistantBubble()
        Blank()
      }
    }
    .width('100%')
    .padding({ left: AppSpace.PAGE_PADDING, right: AppSpace.PAGE_PADDING })
    .opacity(this.appeared ? 1 : 0)
    .translate({ y: this.appeared ? 0 : 8 })
    .scale({ x: this.appeared ? 1 : 0.985, y: this.appeared ? 1 : 0.985 })
    .animation({ duration: 320, curve: Curve.EaseOut })
  }
}
