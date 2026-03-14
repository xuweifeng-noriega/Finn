//
//  FinnAvatar.swift
//  Finn
//
//  精明狐狸 Finn 的头像
//  几何简约风格，5种表情；支持更换主题色、自定义图片、表情与出场动画
//
//  如何更换 Finn 的形象：
//  1) 主题色：在「设置」-「Finn 形象」中选择 橙狐 / 深色 / 薄荷，会全局生效。
//  2) 自定义图片：在 Assets 中添加图片（如 "finn_custom"），使用
//     FinnAvatar(size: 40, expression: .normal, customImageName: "finn_custom") 即可用图片替代绘制头像。
//  3) 针对不同用户输入换表情：AI 返回的 emotion_code 已映射为 5 种表情（见 ContentView.finnExpression(from:)），
//     待命→normal，分析→calculating，警觉→shocked，认可→impressed，质疑→judging；新消息头像带出场动画，加载中带呼吸动画。
//

import SwiftUI

// MARK: - Finn 表情枚举（根据用户输入 / emotion_code 切换）

enum FinnExpression: String, Codable {
    case normal      // 默认：眼睛半眯，嘴角平
    case judging     // 质疑：一边眉毛挑高，眼睛眯成线
    case calculating // 计算：双眼略微眯起，专注
    case impressed   // 赞许：眼睛稍微睁大，嘴角微扬
    case shocked     // 震惊：眼睛圆睁（少有的失态）
}

// MARK: - Finn 形象主题（更换整体配色）

enum FinnAvatarTheme: String, CaseIterable {
    case orange  // 默认橙狐
    case dark    // 深色
    case mint    // 薄荷绿调
    
    var faceColor: Color {
        switch self {
        case .orange: return Color(hex: "E8651A")
        case .dark: return Color(hex: "2C2C2E")
        case .mint: return Color(hex: "4DB6A0")
        }
    }
    var centerColor: Color {
        switch self {
        case .orange: return Color(hex: "FFF0E0")
        case .dark: return Color(hex: "3A3A3C")
        case .mint: return Color(hex: "E8F5F2")
        }
    }
    var earInnerColor: Color {
        switch self {
        case .orange: return Color(hex: "FFB6A0")
        case .dark: return Color(hex: "48484A")
        case .mint: return Color(hex: "A8D5CC")
        }
    }
}

// MARK: - Finn 头像视图

struct FinnAvatar: View {
    let size: CGFloat
    let expression: FinnExpression
    /// 若传入 Asset 名称，则用图片替代绘制头像（方便更换成照片/插画）
    let customImageName: String?
    /// 主题色，仅在使用绘制头像时生效
    let theme: FinnAvatarTheme
    
    init(size: CGFloat = 40, expression: FinnExpression = .normal, customImageName: String? = nil, theme: FinnAvatarTheme = .orange) {
        self.size = size
        self.expression = expression
        self.customImageName = customImageName
        self.theme = theme
    }
    
    var body: some View {
        Group {
            if let name = customImageName, !name.isEmpty {
                Image(name)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
            } else {
                drawnAvatar
            }
        }
        .frame(width: size, height: size)
    }
    
    private var drawnAvatar: some View {
        Canvas { context, canvasSize in
            // 计算缩放比例
            let scale = size / 100.0
            
            // 脸部主体
            drawFace(context: context, scale: scale)
            
            // 脸部中心
            drawFaceCenter(context: context, scale: scale)
            
            // 左耳 / 右耳
            drawEar(context: context, scale: scale, isLeft: true)
            drawEar(context: context, scale: scale, isLeft: false)
            
            // 眼睛和眉毛（随 expression 变化）
            drawEyes(context: context, scale: scale, expression: expression)
            
            // 鼻子 / 嘴巴
            drawNose(context: context, scale: scale)
            drawMouth(context: context, scale: scale, expression: expression)
        }
    }
    
    // MARK: - 绘制函数
    
    private func drawFace(context: GraphicsContext, scale: CGFloat) {
        var path = Path()
        
        // 狐狸脸的几何形状（五边形，底部尖）
        path.move(to: CGPoint(x: 50 * scale, y: 15 * scale)) // 顶部
        path.addLine(to: CGPoint(x: 75 * scale, y: 40 * scale)) // 右上
        path.addLine(to: CGPoint(x: 70 * scale, y: 75 * scale)) // 右下
        path.addLine(to: CGPoint(x: 50 * scale, y: 95 * scale)) // 底部尖角
        path.addLine(to: CGPoint(x: 30 * scale, y: 75 * scale)) // 左下
        path.addLine(to: CGPoint(x: 25 * scale, y: 40 * scale)) // 左上
        path.closeSubpath()
        
        context.fill(path, with: .color(theme.faceColor))
    }
    
    private func drawFaceCenter(context: GraphicsContext, scale: CGFloat) {
        var path = Path()
        
        // 脸部中心暖白区域（倒水滴形）
        path.move(to: CGPoint(x: 50 * scale, y: 35 * scale))
        path.addLine(to: CGPoint(x: 60 * scale, y: 50 * scale))
        path.addQuadCurve(
            to: CGPoint(x: 50 * scale, y: 85 * scale),
            control: CGPoint(x: 62 * scale, y: 70 * scale)
        )
        path.addQuadCurve(
            to: CGPoint(x: 40 * scale, y: 50 * scale),
            control: CGPoint(x: 38 * scale, y: 70 * scale)
        )
        path.closeSubpath()
        
        context.fill(path, with: .color(theme.centerColor))
    }
    
    private func drawEar(context: GraphicsContext, scale: CGFloat, isLeft: Bool) {
        let xMultiplier: CGFloat = isLeft ? -1 : 1
        let baseX: CGFloat = 50 * scale
        
        // 外耳
        var outerPath = Path()
        outerPath.move(to: CGPoint(x: baseX + (xMultiplier * 25 * scale), y: 20 * scale))
        outerPath.addLine(to: CGPoint(x: baseX + (xMultiplier * 35 * scale), y: 5 * scale))
        outerPath.addLine(to: CGPoint(x: baseX + (xMultiplier * 30 * scale), y: 25 * scale))
        outerPath.closeSubpath()
        context.fill(outerPath, with: .color(theme.faceColor))
        
        // 内耳
        var innerPath = Path()
        innerPath.move(to: CGPoint(x: baseX + (xMultiplier * 27 * scale), y: 18 * scale))
        innerPath.addLine(to: CGPoint(x: baseX + (xMultiplier * 32 * scale), y: 10 * scale))
        innerPath.addLine(to: CGPoint(x: baseX + (xMultiplier * 29 * scale), y: 22 * scale))
        innerPath.closeSubpath()
        context.fill(innerPath, with: .color(theme.earInnerColor))
    }
    
    private func drawEyes(context: GraphicsContext, scale: CGFloat, expression: FinnExpression) {
        let eyeColor = Color(hex: "1A0A00")
        let leftEyeX: CGFloat = 42 * scale
        let rightEyeX: CGFloat = 58 * scale
        let eyeY: CGFloat = 48 * scale
        
        switch expression {
        case .normal:
            // 半眯的眼睛（短弧线）
            drawHalfClosedEye(context: context, x: leftEyeX, y: eyeY, scale: scale)
            drawHalfClosedEye(context: context, x: rightEyeX, y: eyeY, scale: scale)
            
        case .judging:
            // 左眼眯成线，右眼半睁
            drawLineEye(context: context, x: leftEyeX, y: eyeY, scale: scale)
            drawHalfClosedEye(context: context, x: rightEyeX, y: eyeY, scale: scale)
            // 右眉毛挑高
            drawRaisedBrow(context: context, x: rightEyeX, y: eyeY - 6 * scale, scale: scale)
            
        case .calculating:
            // 双眼略微眯起
            drawNarrowEye(context: context, x: leftEyeX, y: eyeY, scale: scale)
            drawNarrowEye(context: context, x: rightEyeX, y: eyeY, scale: scale)
            // 微皱眉
            drawFocusedBrow(context: context, x: leftEyeX, y: eyeY - 5 * scale, scale: scale)
            drawFocusedBrow(context: context, x: rightEyeX, y: eyeY - 5 * scale, scale: scale)
            
        case .impressed:
            // 眼睛稍微睁大（小圆点）
            context.fill(
                Circle().path(in: CGRect(x: leftEyeX - 2 * scale, y: eyeY - 2 * scale,
                                        width: 4 * scale, height: 4 * scale)),
                with: .color(eyeColor)
            )
            context.fill(
                Circle().path(in: CGRect(x: rightEyeX - 2 * scale, y: eyeY - 2 * scale,
                                        width: 4 * scale, height: 4 * scale)),
                with: .color(eyeColor)
            )
            
        case .shocked:
            // 圆睁的眼睛（较大圆圈）
            context.stroke(
                Circle().path(in: CGRect(x: leftEyeX - 4 * scale, y: eyeY - 4 * scale,
                                        width: 8 * scale, height: 8 * scale)),
                with: .color(eyeColor),
                lineWidth: 1.5 * scale
            )
            context.stroke(
                Circle().path(in: CGRect(x: rightEyeX - 4 * scale, y: eyeY - 4 * scale,
                                        width: 8 * scale, height: 8 * scale)),
                with: .color(eyeColor),
                lineWidth: 1.5 * scale
            )
        }
    }
    
    private func drawHalfClosedEye(context: GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x - 3 * scale, y: y))
        path.addQuadCurve(
            to: CGPoint(x: x + 3 * scale, y: y),
            control: CGPoint(x: x, y: y + 1 * scale)
        )
        context.stroke(path, with: .color(Color(hex: "1A0A00")), lineWidth: 1.5 * scale)
    }
    
    private func drawLineEye(context: GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x - 4 * scale, y: y))
        path.addLine(to: CGPoint(x: x + 4 * scale, y: y))
        context.stroke(path, with: .color(Color(hex: "1A0A00")), lineWidth: 1.5 * scale)
    }
    
    private func drawNarrowEye(context: GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x - 3 * scale, y: y))
        path.addQuadCurve(
            to: CGPoint(x: x + 3 * scale, y: y),
            control: CGPoint(x: x, y: y + 0.5 * scale)
        )
        context.stroke(path, with: .color(Color(hex: "1A0A00")), lineWidth: 1.5 * scale)
    }
    
    private func drawRaisedBrow(context: GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x - 4 * scale, y: y))
        path.addLine(to: CGPoint(x: x + 4 * scale, y: y - 2 * scale))
        context.stroke(path, with: .color(Color(hex: "1A0A00")), lineWidth: 1 * scale)
    }
    
    private func drawFocusedBrow(context: GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x - 3 * scale, y: y))
        path.addQuadCurve(
            to: CGPoint(x: x + 3 * scale, y: y),
            control: CGPoint(x: x, y: y - 1 * scale)
        )
        context.stroke(path, with: .color(Color(hex: "1A0A00")), lineWidth: 1 * scale)
    }
    
    private func drawNose(context: GraphicsContext, scale: CGFloat) {
        let nosePath = Path(ellipseIn: CGRect(
            x: 48 * scale,
            y: 58 * scale,
            width: 4 * scale,
            height: 5 * scale
        ))
        context.fill(nosePath, with: .color(Color(hex: "1A0A00")))
    }
    
    private func drawMouth(context: GraphicsContext, scale: CGFloat, expression: FinnExpression) {
        var path = Path()
        let mouthY: CGFloat = 66 * scale
        
        switch expression {
        case .normal, .judging, .calculating:
            // 平直的嘴（一条短线）
            path.move(to: CGPoint(x: 46 * scale, y: mouthY))
            path.addLine(to: CGPoint(x: 54 * scale, y: mouthY))
            
        case .impressed:
            // 嘴角微扬
            path.move(to: CGPoint(x: 46 * scale, y: mouthY))
            path.addQuadCurve(
                to: CGPoint(x: 54 * scale, y: mouthY),
                control: CGPoint(x: 50 * scale, y: mouthY + 1.5 * scale)
            )
            
        case .shocked:
            // 小 O 型
            let shockedMouth = Path(ellipseIn: CGRect(
                x: 48 * scale,
                y: mouthY - 2 * scale,
                width: 4 * scale,
                height: 4 * scale
            ))
            context.stroke(shockedMouth, with: .color(Color(hex: "1A0A00")), lineWidth: 1 * scale)
            return
        }
        
        context.stroke(path, with: .color(Color(hex: "1A0A00")), lineWidth: 1.2 * scale)
    }
}

// MARK: - 预览

#Preview("All Expressions") {
    VStack(spacing: 20) {
        HStack(spacing: 20) {
            VStack {
                FinnAvatar(size: 80, expression: .normal)
                Text("Normal")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            
            VStack {
                FinnAvatar(size: 80, expression: .judging)
                Text("Judging")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            
            VStack {
                FinnAvatar(size: 80, expression: .calculating)
                Text("Calculating")
                    .font(.caption)
                    .foregroundColor(.white)
            }
        }
        
        HStack(spacing: 20) {
            VStack {
                FinnAvatar(size: 80, expression: .impressed)
                Text("Impressed")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            
            VStack {
                FinnAvatar(size: 80, expression: .shocked)
                Text("Shocked")
                    .font(.caption)
                    .foregroundColor(.white)
            }
        }
    }
    .padding(40)
    .background(Color.finnBlack)
}
