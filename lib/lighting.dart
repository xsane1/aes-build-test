import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'fixture_assets.dart';

enum LightKind { par, sharpy, ledBar, retroWheel, blinder }
enum ShowPattern { steady, pulse, chase, sweep }

class StageLight {
  final LightKind kind;
  final double x, y, angle, size, intensity;
  final Color color;
  final bool enabled, showBody;
  final int eyes, wings;
  final double rotationSpeed;
  final bool gobo;
  const StageLight({required this.kind, required this.x, required this.y,
    this.angle=0, this.size=0.55, this.intensity=0.8,
    this.color=const Color(0xff66aaff), this.enabled=true, this.showBody=true, this.eyes=4,this.wings=3,
    this.rotationSpeed=0.5,this.gobo=false});
  StageLight copyWith({double? x,double? y,double? angle,double? size,
    double? intensity,Color? color,bool? enabled,bool? showBody,int? eyes,int? wings,double? rotationSpeed,bool? gobo}) => StageLight(
      kind:kind,x:x??this.x,y:y??this.y,angle:angle??this.angle,
      size:size??this.size,intensity:intensity??this.intensity,
      color:color??this.color,enabled:enabled??this.enabled,showBody:showBody??this.showBody,
      eyes:eyes??this.eyes,wings:wings??this.wings,rotationSpeed:rotationSpeed??this.rotationSpeed,gobo:gobo??this.gobo);
  Map<String,dynamic> toJson()=>{'kind':kind.name,'x':x,'y':y,'angle':angle,
    'size':size,'intensity':intensity,'color':color.toARGB32(),'enabled':enabled,'showBody':showBody,'eyes':eyes,'wings':wings,'rotationSpeed':rotationSpeed,'gobo':gobo};
  factory StageLight.fromJson(Map<String,dynamic> j) => StageLight(
    kind:LightKind.values.byName(j['kind'] as String),
    x:(j['x'] as num).toDouble().clamp(0,1).toDouble(),
    y:(j['y'] as num).toDouble().clamp(0,1).toDouble(),
    angle:(j['angle'] as num).toDouble().clamp(-180,180).toDouble(),
    size:(j['size'] as num).toDouble().clamp(0.15,1).toDouble(),
    intensity:(j['intensity'] as num).toDouble().clamp(0,1).toDouble(),
    color:Color(j['color'] as int),enabled:j['enabled'] as bool? ?? true,
    showBody:j['showBody'] as bool? ?? false,
    eyes:[2,4,8].contains(j['eyes'])?j['eyes'] as int:4,
    wings:j['wings']==4?4:3,
    rotationSpeed:((j['rotationSpeed'] as num?)?.toDouble()??.5).clamp(-2.0,2.0).toDouble(),
    gobo:j['gobo'] as bool? ?? false);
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
      final origin=Offset(light.x*size.width,light.y*size.height);
      final power=light.enabled?(light.intensity*master*envelope(i,beat)).clamp(0.0,1.0).toDouble():0.0;
      final sweep=(pattern==ShowPattern.sweep&&light.kind==LightKind.sharpy)
        ? 27*math.sin(beat*math.pi*.25+i*.8):0.0;
      final rotation=light.kind==LightKind.retroWheel&&light.enabled?clock.value*light.rotationSpeed*math.pi*2:0.0;
      final angle=(light.angle+sweep)*math.pi/180+rotation;
      canvas.save();canvas.translate(origin.dx,origin.dy);canvas.rotate(angle);
      if(light.showBody)drawBody(canvas,size,light,sweep*math.pi/180);
      if(power>.002){
        switch(light.kind){
          case LightKind.sharpy: beam(canvas,size,light,power);
            if(light.gobo)goboPattern(canvas,size,light,power);
            break;
          case LightKind.par: par(canvas,size,light,power);break;
          case LightKind.ledBar: ledBar(canvas,size,light,power,beat,i);break;
          case LightKind.retroWheel: retroWheel(canvas,size,light,power);break;
          case LightKind.blinder: blinder(canvas,size,light,power);break;
        }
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
    c.save();c.scale(1,1.4);
    bloom(c,Offset(0,-radius*.35),radius,l.color,power*.26);
    c.restore();
    final u=screen.width*l.size;
    final r=u*.095;
    bloom(c,Offset.zero,r*2.3,l.color,power*.35);
    for(var ring=0;ring<4;ring++){
      final count=[6,12,16,20][ring];
      final rr=[24,47,70,93][ring]/160*r;
      for(var j=0;j<count;j++){
        final a=j*math.pi*2/count+ring*.15;
        final p=Offset(math.cos(a)*rr,math.sin(a)*rr);
        c.drawCircle(p,r*.055,Paint()..blendMode=BlendMode.plus..color=tint(l.color,power*.95));
      }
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
  // Transparent image sprites are pre-rasterized once, not rebuilt every frame.
  void sprite(Canvas c,String name,Rect dst,{Color? color,double power=1}){
    final image=FixtureAssets.images[name];
    if(image==null)return;
    final paint=Paint()..filterQuality=FilterQuality.medium;
    if(color!=null){
      paint.blendMode=BlendMode.plus;
      paint.colorFilter=ColorFilter.mode(tint(color,power),BlendMode.srcIn);
    }
    c.drawImageRect(image,Rect.fromLTWH(0,0,image.width.toDouble(),image.height.toDouble()),dst,paint);
  }
  List<Offset> blinderCells(Size s,StageLight l){
    final unit=s.width*.066*l.size;
    final columns=l.eyes==8?4:2;
    final rows=l.eyes==2?1:2;
    return [for(var y=0;y<rows;y++)for(var x=0;x<columns;x++)
      Offset((x-(columns-1)/2)*unit,(y-(rows-1)/2)*unit)];
  }
  void drawBody(Canvas c,Size s,StageLight l,double sweep){
    final u=s.width*l.size;
    switch(l.kind){
      case LightKind.par:
        sprite(c,'par',Rect.fromCenter(center:Offset.zero,width:u*.19,height:u*.19));
        break;
      case LightKind.sharpy:
        c.save();c.rotate(-sweep);
        sprite(c,'sharpy_base',Rect.fromCenter(center:Offset(0,u*.035),width:u*.22,height:u*.22));
        c.restore();
        sprite(c,'sharpy_head',Rect.fromCenter(center:Offset.zero,width:u*.095,height:u*.13));
        break;
      case LightKind.ledBar:
        final w=s.width*(.13+.35*l.size);
        sprite(c,'bar',Rect.fromCenter(center:Offset.zero,width:w*1.09,height:w*1.09*68/480));
        break;
      case LightKind.blinder:
        final unit=u*.066;
        final cols=l.eyes==8?4:2,rows=l.eyes==2?1:2;
        sprite(c,'blinder${l.eyes}',Rect.fromCenter(center:Offset.zero,width:unit*(cols+.24),height:unit*(rows+.24)));
        break;
      case LightKind.retroWheel:
        // The fixed mounting hub is below the complete rotating wing assembly.
        sprite(c,'wheel${l.wings}',Rect.fromCenter(center:Offset.zero,width:u*.29,height:u*.29));
        break;
    }
  }
  void blinder(Canvas c,Size s,StageLight l,double power){
    final unit=s.width*l.size*.066;
    final cells=blinderCells(s,l);
    // Broad soft wash and smoothly modulated eyes. No rapid strobe mode.
    bloom(c,Offset.zero,s.width*(.20+.30*l.size),l.color,power*.13);
    for(final p in cells){
      bloom(c,p,unit*1.3,l.color,power*.48);
      c.drawCircle(p,unit*.36,Paint()..blendMode=BlendMode.plus
        ..shader=ui.Gradient.radial(p,unit*.36,[
          tint(const Color(0xfffff4dc),power*.95),tint(l.color,power*.85),
          tint(l.color,power*.12)],[0,.67,1]));
    }
  }
  void retroWheel(Canvas c,Size s,StageLight l,double power){
    final u=s.width*l.size;
    final dst=Rect.fromCenter(center:Offset.zero,width:u*.29,height:u*.29);
    final key='wheel${l.wings}';
    final r=u*.145;
    for(var j=0;j<l.wings;j++){
      final a=j*math.pi*2/l.wings-math.pi/2+(l.wings==4?math.pi/4:0);
      final p=Offset(math.cos(a)*r*.65,math.sin(a)*r*.65);
      bloom(c,p,r*.65,l.color,power*.15);
    }
    sprite(c,'${key}_rgb',dst,color:l.color,power:power*.92);
    sprite(c,'${key}_cob',dst,color:const Color(0xffffc16b),power:power*.98);
    bloom(c,Offset.zero,r*.42,l.color,power*.35);
  }
  void goboPattern(Canvas c,Size s,StageLight l,double power){
    // Stylized rotating aerial pattern, not a physical optical simulation.
    final center=Offset(0,-s.height*.49);
    final r=s.width*(.035+.045*l.size);
    final phase=clock.value*l.rotationSpeed*math.pi*2;
    for(var j=0;j<6;j++){
      final a=phase+j*math.pi/3;
      final p=center+Offset(math.cos(a)*r,math.sin(a)*r);
      bloom(c,p,r*.44,l.color,power*haze*.24);
    }
  }
  @override bool shouldRepaint(covariant LightingPainter old)=>true;
}
