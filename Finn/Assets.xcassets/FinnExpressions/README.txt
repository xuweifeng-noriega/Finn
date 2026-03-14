Finn 表情图片归纳
================

此文件夹用于存放不同表情的 Finn 图片，方便在 Assets 中统一管理。

已创建的 imageset（可往里拖入对应图片）：
  • FinnNormal     - 默认/待命
  • FinnJudging    - 质疑
  • FinnCalculating - 分析/计算中
  • FinnImpressed  - 赞许/认可
  • FinnShocked    - 警觉/震惊

使用方式：
  1. 在 Xcode 中打开 Assets.xcassets，点开 FinnExpressions 分组。
  2. 选中 FinnNormal，将你想要的 Finn 头像图片拖入 1x / 2x / 3x 槽位（或只放一张通用图）。
     → 对话页中所有 Finn 的头像（消息气泡旁、加载中）都会使用这张图。
  3. 其他表情图（FinnJudging、FinnCalculating 等）可在代码中按需引用：
     "FinnNormal", "FinnJudging", "FinnCalculating", "FinnImpressed", "FinnShocked"

注：对话中的 Finn 头像已固定使用 FinnNormal；请务必在 FinnNormal.imageset 中放入图片，否则会显示空白。
