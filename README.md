# Still Pet for macOS

用自己的透明 PNG 或 JPEG 做一只静态桌宠。程序用 Swift 和 AppKit 编写，在本机运行，支持手动切图、多显示器拖动和置顶。没有自动播放、联网、录屏或开机启动功能。

## 构建

在已安装 Xcode Command Line Tools 的 Mac 上，将一组有权使用的图片放到独立文件夹中。按文件名排序，可以用 01、02 等前缀指定次序。构建时会把该文件夹顶层的所有 PNG、JPG 和 JPEG 文件打包到应用中。请指定一个尚不存在的目标路径。

```bash
git clone https://github.com/michalflowers245-alt/still-pet-mac.git
cd still-pet-mac
./build.sh ./pictures ./StillPet.app
./StillPet.app/Contents/MacOS/StillPet --check
open ./StillPet.app
```

示例假设你已将图片放在仓库下的 pictures 目录。构建使用当前 Mac 架构和本地临时签名。自检需要图形登录会话，检查图片载入、五档大小、屏幕边缘定位和菜单状态。已在 Apple Silicon、macOS 26.5.1 上测试。

## 操作

- 单击切到下一张。按住拖动可定位。
- 右键或点菜单栏的时钟图标，可选图、调大小、切换置顶和鼠标穿透、隐藏或退出。
- 开启穿透后，用菜单栏时钟恢复。重新启动应用也会关闭穿透。
- 位置、图片序号、大小和置顶状态保存在本机偏好中。不同构建默认使用同一组偏好。

MIT 适用于原创程序源码。仓库未附带角色素材，详见 [LICENSE-SCOPE.md](LICENSE-SCOPE.md)。
