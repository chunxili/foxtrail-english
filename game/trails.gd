extends Control
# Deterministic trail streaks and weather, rendered behind the quiz.
var rush=0.0
var climate=0
var seconds=0.0
var dust=0.0
var center=0.0
func _draw():
 if climate==1 or climate==3:
  var snow=climate==3
  for i in 48:
   var pt=Vector2(fposmod(i*79.4-seconds*34,size.x),fposmod(i*125.2+seconds*(60 if snow else 510),size.y))
   if snow:draw_circle(pt,1.2+(i%3),Color(1,1,1,0.76))
   else:draw_line(pt,pt+Vector2(-2,13),Color(0.82,0.96,1,0.42),1.6)
 if rush>0.05:
  for i in 18:
   var src=Vector2(size.x*0.5,size.y*0.47)
   var ray=Vector2(-1 if i%2 else 1,sin(i*37)*2.2)
   var start=src+ray*(155+fposmod(seconds*243+i*89,98))
   draw_line(start,start+ray*43,Color(1,0.99,0.72,rush*0.64),2.4,true)
 if dust>0:
  for i in 11:
   var t=fposmod(seconds*2.8+i*0.32,1)
   var pt=Vector2(center+sin(i*13)*(16+40*t),size.y*0.735+t*66)
   draw_circle(pt,3+7*t,Color(1,0.88,0.6,(1-t)*dust*0.63))
