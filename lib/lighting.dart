import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

enum LightKind { par, sharpy, ledBar }
enum ShowPattern { steady, pulse, chase, sweep }

class StageLight {
  final LightKind kind;
  final double x, y, angle, size, intensity;
  final Color color;
  final bool enabled;
  const StageLight({required this.kind, required this.x, required this.y,
    this.angle=0, this.size=0.55, this.intensity=0.8,
    this.color=const Color(0xff66aaff), this.enabled=true});
  StageLight copyWith({double? x,double? y,double? angle,double? size,
    double? intensity,Color? color,bool? enabled}) => StageLight(
      kind:kind,x:x??this.x,y:y??this.y,angle:angle??this.angle,
      size:size??this.size,intensity:intensity??this.intensity,
      color:color??this.color,enabled:enabled??this.enabled);
  Map<String,dynamic> toJson()=>{'kind':kind.name,'x':x,'y':y,'angle':angle,
    'size':size,'intensity':intensity,'color':color.toARGB32(),'enabled':enabled};
  factory StageLight.fromJson(Map<String,dynamic> j) => StageLight(
    kind:LightKind.values.byName(j['kind'] as String),
    x:(j['x'] as num).toDouble().clamp(0,1).toDouble(),
    y:(j['y'] as num).toDouble().clamp(0,1).toDouble(),
    angle:(j['angle'] as num).toDouble().clamp(-180,180).toDouble(),
    size:(j['size'] as num).toDouble().clamp(0.15,1).toDouble(),
    intensity:(j['intensity'] as num).toDouble().clamp(0,1).toDouble(),
    color:Color(j['color'] as int),enabled:j['enabled'] as bool? ?? true);
}

class LightingPainter extends CustomPainter {
  final ui.Image? photo;
  final List<StageLight> lights;
  final int selected;
  final ValueNotifier<double> clock;
  final ShowPattern pattern;
  final double tempo, haze, master;
  final bool editing;
  LightingPainter({required this.photo,required this.lights,required this.selected,
    required this.clock,required this.pattern,required this.tempo,
    required this.haze,required this.master,required this.editing}):super(repaint:clock);

  Color tint(Color c,double alpha)=>c.withAlpha((alpha.clamp(0.0,1.0)*255).round());
  double envelope(int index,double beat){
    switch(pattern){
      case ShowPattern.steady: return 1;
      case ShowPattern.pulse:
        final phase=beat%1;
        return .18+.82*math.exp(-phase*5);
      case ShowPattern.chase:
        final count=math.max(1,lights.length);
        final current=(beat.floor()%count);
        return current==index ? 1 : .12;
      case ShowPattern.sweep:
        return .55+.45*(.5+.5*math.sin(beat*math.pi*.5+index*.9));
    }
  }
  @override void paint(Canvas canvas,Size size){
    final rect=Offset.zero&size;
    canvas.save();canvas.clipRect(rect);
    canvas.drawRect(rect,Paint()..color=const Color(0xff0a0e15));
    if(photo!=null){
      paintImage(canvas:canvas,rect:rect,image:photo!,fit:BoxFit.cover,
        filterQuality:FilterQuality.medium);
    }else{
      final p=TextPainter(text:const TextSpan(text:'Import a real DJ setup photo',
        style:TextStyle(color:Color(0xff9fa9ba),fontSize:14)),
        textDirection:TextDirection.ltr)..layout(maxWidth:size.width-24);
      p.paint(canvas,Offset((size.width-p.width)/2,(size.height-p.height)/2));
    }
    final beat=clock.value*tempo/60;
    for(var i=0;i<lights.length;i++){
      final light=lights[i];
      if(!light.enabled)continue;
      final origin=Offset(light.x*size.width,light.y*size.height);
      final power=(light.intensity*master*envelope(i,beat)).clamp(0.0,1.0).toDouble();
      if(power<.002)continue;
      final sweep=(pattern==ShowPattern.sweep&&light.kind==LightKind.sharpy)
        ? 27*math.sin(beat*math.pi*.25+i*.8):0.0;
      final angle=(light.angle+sweep)*math.pi/180;
      canvas.save();canvas.translate(origin.dx,origin.dy);canvas.rotate(angle);
      if(light.kind==LightKind.sharpy){
        beam(canvas,size,light,power);
      }else if(light.kind==LightKind.par){
        par(canvas,size,light,power);
      }else{
        ledBar(canvas,size,light,power,beat,i);
      }
      canvas.restore();
    }
    if(editing){
      for(var i=0;i<lights.length;i++){
        final l=lights[i];final p=Offset(l.x*size.width,l.y*size.height);
        final selectedLight=i==selected;
        canvas.drawCircle(p,selectedLight?12:7,Paint()
          ..style=PaintingStyle.stroke..strokeWidth=selectedLight?1.8:1
          ..color=selectedLight?Colors.white:Colors.white54);
        if(selectedLight){
          canvas.drawLine(p-const Offset(4,0),p+const Offset(4,0),Paint()..color=Colors.white);
          canvas.drawLine(p-const Offset(0,4),p+const Offset(0,4),Paint()..color=Colors.white);
        }
      }
    }
    canvas.restore();
  }
  void bloom(Canvas c,Offset p,double radius,Color color,double amount){
    if(radius<=0)return;
    c.drawCircle(p,radius,Paint()..blendMode=BlendMode.plus
      ..shader=ui.Gradient.radial(p,radius,[
        tint(color,amount),tint(color,amount*.32),tint(color,0)
      ],[0,.23,1]));
  }
  void beam(Canvas c,Size screen,StageLight l,double power){
    final length=screen.height*(.75+l.size*.65);
    final aperture=screen.width*(.006+.012*l.size);
    final spread=screen.width*(.025+.055*l.size);
    // Wide, low-intensity envelope plus a narrower bright optical core.
    for(var k=0;k<5;k++){
      final f=1-k*.17;
      final a=aperture*f,b=spread*f;
      final path=Path()..moveTo(-a,0)..lineTo(-b,-length)
        ..lineTo(b,-length)..lineTo(a,0)..close();
      c.drawPath(path,Paint()..blendMode=BlendMode.plus
        ..shader=ui.Gradient.linear(Offset.zero,Offset(0,-length),[
          tint(l.color,power*haze*(.12+k*.025)),
          tint(l.color,power*haze*(.08+k*.018)),
          tint(l.color,0)
        ],[0,.38,1]));
    }
    bloom(c,Offset.zero,screen.width*.08*l.size,l.color,power*.43);
    c.drawOval(Rect.fromCenter(center:Offset.zero,width:aperture*2.4,height:aperture*1.4),
      Paint()..blendMode=BlendMode.plus..color=tint(Colors.white,power*.84));
  }
  void par(Canvas c,Size screen,StageLight l,double power){
    final radius=screen.width*(.12+.35*l.size);
    // A soft wash is intentionally weaker than the lens highlight.
    c.save();c.scale(1,1.4);
    bloom(c,Offset(0,-radius*.35),radius,l.color,power*.26);
    c.restore();
    bloom(c,Offset.zero,screen.width*.065*l.size,l.color,power*.65);
    final r=screen.width*.022*l.size;
    for(var j=0;j<7;j++){
      final a=j*math.pi/3;
      final p=j==6?Offset.zero:Offset(math.cos(a)*r,math.sin(a)*r);
      bloom(c,p,r*.53,l.color,power*.58);
      c.drawCircle(p,r*.22,Paint()..blendMode=BlendMode.plus
        ..color=tint(Colors.white,power*.55));
    }
  }
  void ledBar(Canvas c,Size screen,StageLight l,double power,double beat,int index){
    final w=screen.width*(.13+.35*l.size);
    final step=w/12;
    for(var j=0;j<12;j++){
      final chase=pattern==ShowPattern.chase
        ? (((beat*3).floor()+j+index)%12<4?1.0:.12):1.0;
      final p=Offset(-w/2+step*(j+.5),0);
      bloom(c,p,step*1.7,l.color,power*chase*.38);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:p,width:step*.64,height:step*.45),const Radius.circular(2)),
        Paint()..blendMode=BlendMode.plus..color=tint(l.color,power*chase));
    }
  }
  @override bool shouldRepaint(covariant LightingPainter old)=>true;
}
