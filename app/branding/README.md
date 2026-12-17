# 衣序

「衣」代表每天穿的单品，「序」代表把衣橱整理得有条理。图标用衣架勾出轮廓，底部两片翻领相接。墨黑底色呼应应用的深色按钮，淡紫色右领让小图标也能辨认。

[设计原图](yixu.png) 为 1254 × 1254 的不透明方形 PNG。[桌面图标](icons/1024.png) 与其余尺寸均按原比例缩小，保留背景和四周留白，由系统应用圆形或圆角遮罩。登录页使用 [192 像素图标](icons/192.png)。原图和大尺寸导出文件无需放入 Flutter 资源包。

在仓库根目录运行 `python3 tools/configure_brand.py` 将名称和图标同步至已生成的平台工程。可指定 `android`、`ios` 或 `web`。变更名称时同步 `app/lib/app/brand.dart`、平台脚本与测试。替换设计时按 icons 目录中的边长导出同名 RGB PNG。

## 生成记录

使用内置 imagegen 生成原图，最终提示词如下。

> Square full bleed 1:1 mobile app icon artwork for a minimalist personal wardrobe app named 衣序. One distinctive graphic centered on a perfectly flat solid ink charcoal #191C21 background going all the way to the four square edges. A single bold ivory white clothes hanger with a beautifully simple curved open hook and broad sculpted sloping shoulders that fold inward into a crisp layered V shirt collar. One short folded flap is soft periwinkle lavender, like the underside of a ribbon, the remaining silhouette bright ivory. Express a tailored shirt collar and clothes hanger as a single inseparable elegant geometric glyph, triangular negative space, confident wide strokes, subtle rounded edges. High contrast, spare premium fashion brand, flat vector-like editorial identity, immediately legible at 32 pixels. Balanced centered glyph entirely contained in the central 62 percent width and 62 percent height with generous equal charcoal breathing space on every side. No text, no letters, no numbers, no extra symbols, no shadows, no gradients, no texture, no border, no outer rounded square, no separate app tile, no mockup, no presentation. Only the single glyph on the solid square field.
