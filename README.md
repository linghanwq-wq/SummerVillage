# 夏日乡间物语（开发代号）

原创 Godot 4 安卓横屏游戏原型。

## 当前原型
- 横屏显示
- 按住屏幕左半边向左移动，按住右半边向右移动
- 双指快速点击弹出退出确认
- NPC 对话、地点切换
- 原创占位场景图形（正式立绘、背景、配音与音乐尚未加入）

## 构建
上传项目文件到 GitHub 仓库后，进入 Actions，运行 Build Android APK 工作流。成功后从 Artifacts 下载 APK。

这是开发原型，不是完整成品。正式角色、美术、音频、服装系统、好感度、剧情和存档会在后续版本逐步加入。


## Gameplay foundation update
- Three connected side-view areas: village, forest path, and seaside boardwalk.
- Hold the left or right half of the screen to walk; keyboard A/D is available in desktop testing.
- Talk interaction is distance-gated; dialogue increases affection.
- Collectible shells, area transitions, and local save/load are included.
- Character visuals in this milestone are procedural placeholders; replace with licensed animated sprite sheets in the art pass.


## Art pass 01
- Added three original vector-painted 1280x720 backgrounds for the village, forest and seaside routes.
- Added a high-resolution character atlas and replaced the old primitive character drawing with animated sprite-atlas playback.
- The current art pass is an in-progress foundation; final hand-painted character illustrations, unique NPC designs, richer animation frames, music and voice assets are still planned.
