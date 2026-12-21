# 素材和依赖

- 引擎 [Godot Engine 4.4.1](https://github.com/godotengine/godot/tree/4.4.1-stable) 使用 MIT 许可。见 [原文](Godot-LICENSE.txt) 和[引擎所用第三方组件声明](Godot-COPYRIGHT.txt)。
- game/art 的 60 张题图来自 [Twemoji v16.0.1](https://github.com/jdecked/twemoji/tree/v16.0.1/assets/72x72)，© Twitter, Inc. and other contributors，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。PNG 文件按单词重命名，画面未改动。见 [许可全文](Twemoji-LICENSE.txt)。
- game/voice 为合成英语语音，使用 [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) 的 af_heart、bf_emma 和 [kokoro-onnx](https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0) 生成。仓库不含语音模型。自定义单词和中文反馈调用本机语音引擎。
- Android 构建使用 [tess-two 9.1.0](https://github.com/rmtheis/tess-two) 和 [Tesseract 3.04 英语数据](https://github.com/tesseract-ocr/tessdata/tree/3.04.00)，见 [Apache 2.0](Apache-2.0.txt)。图像处理依赖 [Leptonica](https://github.com/DanBloomberg/leptonica/blob/master/leptonica-license.txt)、[libjpeg](https://www.ijg.org/) 和 [libpng](http://www.libpng.org/pub/png/src/libpng-LICENSE.txt)。This software is based in part on the work of the Independent JPEG Group.
- 词汇范围参考[人民教育出版社 PEP 三年级上册](https://www.pep.com.cn/zslth/yyptypzj/xypep/3s/)、[PEP 三上第三单元词表](https://ss.aihu.cn/books/pep3/unit3)、[外研三起三上教材模块词表](https://www.yeyulingfeng.com/wendang/91688499.html)。仅用于核对选词归属，未收录课文、原版插图和教材录音。使用前请按孩子实际版本复核。
- 角色、地图和音效由项目代码生成。无商业游戏资产。
