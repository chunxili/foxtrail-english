extends RefCounted
const GROUPS=[
"cat猫🐈 dog狗🐕 rabbit兔子🐇 bird鸟🐦 fish鱼🐟 tiger老虎🐅 elephant大象🐘 monkey猴子🐒 panda熊猫🐼 bear熊🐻 duck鸭子🦆 lion狮子🦁",
"apple苹果🍎 banana香蕉🍌 orange橙子🍊 pear梨🍐 grape葡萄🍇 strawberry草莓🍓 watermelon西瓜🍉 bread面包🍞 milk牛奶🥛 egg鸡蛋🥚 rice米饭🍚 carrot胡萝卜🥕",
"pen钢笔🖊 pencil铅笔✏ book书📕 bag书包🎒 ruler尺子📏 chair椅子🪑 desk书桌 clock时钟🕒 school学校🏫 teacher老师 classroom教室 library图书馆",
"sunny晴朗的☀ rainy下雨的🌧 snowy下雪的🌨 windy有风的💨 cloudy多云的☁ cold寒冷的🥶 coat外套🧥 dress连衣裙👗 socks袜子🧦 shoes鞋子👞 scarf围巾🧣 gloves手套🧤",
"red红色🔴 yellow黄色🟡 green绿色🟢 blue蓝色🔵 black黑色⚫ white白色⚪ purple紫色🟣 brown棕色🟤 one一 two二 three三 four四 five五 six六 seven七 eight八 nine九 ten十",
"eye眼睛👁 ear耳朵👂 nose鼻子👃 hand手✋ mouth嘴👄 foot脚🦶 leg腿🦵 arm手臂 father爸爸 mother妈妈 brother兄弟 sister姐妹 family家庭🏠"]
const BOOKS={
"主题探险":[],
"PEP 三上 · U3 动物选练":["cat","dog","fish","bird","rabbit","panda","elephant","monkey","tiger"],
"外研三起三上 · M3–4 选练":["desk","chair","bird","red","blue","green","yellow","black"],
"我的词表":[]}
static func read_words():
 var words={}
 var icons={}
 for line in GROUPS:
  for pair in line.split(" "):
   var n=0
   while pair.unicode_at(n)<128:n+=1
   var key=pair.left(n)
   var end=pair.unicode_at(pair.length()-1)
   if end<0x4e00 or end>0x9fff:
    icons[key]="res://art/"+key+".png"
    pair=pair.left(-1)
   words[key]=pair.substr(n)
 return [words,icons]
