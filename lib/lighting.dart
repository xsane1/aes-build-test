import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

enum LightKind { par, sharpy, ledBar, retroWheel, blinder }
enum ShowPattern { steady, pulse, chase, sweep }

class StageLight {
  final LightKind kind;
  final double x, y, angle, size, intensity;
  final Color color;
  final bool enabled, showBody;
  final int eyes;
  final double rotationSpeed;
  final bool gobo;
  const StageLight({required this.kind, required this.x, required this.y,
    this.angle=0, this.size=0.55, this.intensity=0.8,
    this.color=const Color(0xff66aaff), this.enabled=true, this.showBody=true, this.eyes=4,
    this.rotationSpeed=0.5,this.gobo=false});
  StageLight copyWith({double? x,double? y,double? angle,double? size,
    double? intensity,Color? color,bool? enabled,bool? showBody,int? eyes,double? rotationSpeed,bool? gobo}) => StageLight(
      kind:kind,x:x??this.x,y:y??this.y,angle:angle??this.angle,
      size:size??this.size,intensity:intensity??this.intensity,
      color:color??this.color,enabled:enabled??this.enabled,showBody:showBody??this.showBody,
      eyes:eyes??this.eyes,rotationSpeed:rotationSpeed??this.rotationSpeed,gobo:gobo??this.gobo);
  Map<String,dynamic> toJson()=>{'kind':kind.name,'x':x,'y':y,'angle':angle,
    'size':size,'intensity':intensity,'color':color.toARGB32(),'enabled':enabled,'showBody':showBody,'eyes':eyes,'rotationSpeed':rotationSpeed,'gobo':gobo};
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
      final angle=(light.angle+sweep)*math.pi/180;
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
  // Original procedural fixture drawings. No external product photos or logos.
  Paint metal(Rect rect)=>Paint()..shader=ui.Gradient.linear(
    rect.topLeft,rect.bottomRight,[const Color(0xff4a4e54),
    const Color(0xff17191d),const Color(0xff090a0c),const Color(0xff303339)],[0,.28,.76,1]);
  void housing(Canvas c,Rect r,double corner){
    final shape=RRect.fromRectAndRadius(r,Radius.circular(corner));
    c.drawRRect(shape.shift(Offset(0,r.height*.08)),Paint()..color=const Color(0x99000000));
    c.drawRRect(shape,metal(r));
    c.drawRRect(shape,Paint()..style=PaintingStyle.stroke..strokeWidth=1
      ..color=const Color(0xff555961));
  }
  void socket(Canvas c,Offset p,double r){
    c.drawCircle(p,r,Paint()..color=const Color(0xff08090b));
    c.drawCircle(p,r*.92,Paint()..shader=ui.Gradient.radial(p-Offset(r*.22,r*.25),r*1.4,
      [const Color(0xff707178),const Color(0xff282a2e),const Color(0xff111215)],[0,.38,1]));
    c.drawCircle(p,r*.64,Paint()..color=const Color(0xff211f1d));
    c.drawCircle(p,r*.84,Paint()..style=PaintingStyle.stroke..strokeWidth=r*.08
      ..color=const Color(0xff737476));
  }
  List<Offset> blinderCells(Size s,StageLight l){
    final unit=s.width*.066*l.size;
    final columns=l.eyes==2?2:4;
    final rows=l.eyes==8?2:1;
    return [for(var y=0;y<rows;y++)for(var x=0;x<columns;x++)
      Offset((x-(columns-1)/2)*unit,(y-(rows-1)/2)*unit)];
  }
  void drawBody(Canvas c,Size s,StageLight l,double sweep){
    final u=s.width*l.size;
    switch(l.kind){
      case LightKind.par:
        final r=u*.044;
        c.drawCircle(Offset(0,r*.12),r*1.16,Paint()..color=const Color(0xff111216));
        c.drawCircle(Offset.zero,r*1.08,metal(Rect.fromCircle(center:Offset.zero,radius:r)));
        c.drawCircle(Offset.zero,r*.84,Paint()..color=const Color(0xff111215));
        for(var j=0;j<7;j++){
          final a=j*math.pi/3;
          socket(c,j==6?Offset.zero:Offset(math.cos(a)*u*.022,math.sin(a)*u*.022),u*.009);
        }
        break;
      case LightKind.sharpy:
        // Base and yoke remain steady while the head rotates in the image plane.
        c.save();c.rotate(-sweep);
        housing(c,Rect.fromCenter(center:Offset(0,u*.088),width:u*.116,height:u*.039),u*.007);
        final yoke=Path()..moveTo(-u*.052,u*.08)..lineTo(-u*.052,u*.023)
          ..quadraticBezierTo(-u*.052,u*.012,-u*.035,u*.012)
          ..lineTo(u*.035,u*.012)..quadraticBezierTo(u*.052,u*.012,u*.052,u*.023)
          ..lineTo(u*.052,u*.08);
        c.drawPath(yoke,Paint()..color=const Color(0xff282b31)..style=PaintingStyle.stroke
          ..strokeWidth=u*.015..strokeCap=StrokeCap.round);
        c.restore();
        housing(c,Rect.fromCenter(center:Offset(0,u*.026),width:u*.071,height:u*.087),u*.015);
        socket(c,Offset.zero,u*.024);
        break;
      case LightKind.ledBar:
        final w=s.width*(.13+.35*l.size);
        housing(c,Rect.fromCenter(center:Offset.zero,width:w*1.06,height:w*.115),w*.018);
        for(var j=0;j<12;j++){
          socket(c,Offset(-w/2+w/12*(j+.5),0),w*.028);
        }
        break;
      case LightKind.blinder:
        final cells=blinderCells(s,l);
        final unit=u*.066;
        final columns=l.eyes==2?2:4;
        final rows=l.eyes==8?2:1;
        housing(c,Rect.fromCenter(center:Offset.zero,width:columns*unit+unit*.24,
          height:rows*unit+unit*.24),unit*.13);
        for(final p in cells){socket(c,p,unit*.44);}
        break;
      case LightKind.retroWheel:
        final r=u*.115;
        final rim=Path();
        for(var j=0;j<6;j++){
          final a=j*math.pi/3-math.pi/2;
          final p=Offset(math.cos(a)*r,math.sin(a)*r);
          if(j==0){rim.moveTo(p.dx,p.dy);}else{rim.lineTo(p.dx,p.dy);}
        }
        rim.close();
        c.drawPath(rim,metal(Rect.fromCircle(center:Offset.zero,radius:r)));
        c.drawPath(rim,Paint()..style=PaintingStyle.stroke..strokeWidth=1.1..color=const Color(0xff666970));
        for(var j=0;j<3;j++){
          final a=j*math.pi*2/3-math.pi/2;
          socket(c,Offset(math.cos(a)*r*.50,math.sin(a)*r*.50),r*.24);
        }
        socket(c,Offset.zero,r*.15);
        for(var j=0;j<36;j++){
          final a=j*math.pi*2/36;
          socket(c,Offset(math.cos(a)*r*.77,math.sin(a)*r*.77),r*.035);
        }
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
    final r=s.width*l.size*.115;
    final phase=clock.value*l.rotationSpeed*math.pi*2;
    const warm=Color(0xffffbb65);
    for(var j=0;j<3;j++){
      final a=j*math.pi*2/3-math.pi/2;
      final p=Offset(math.cos(a)*r*.50,math.sin(a)*r*.50);
      final level=power*(.37+.63*(.5+.5*math.cos(a-phase)));
      bloom(c,p,r*.65,warm,level*.55);
      c.drawCircle(p,r*.18,Paint()..blendMode=BlendMode.plus..color=tint(warm,level*.85));
    }
    for(var j=0;j<36;j++){
      final a=j*math.pi*2/36;
      final p=Offset(math.cos(a)*r*.77,math.sin(a)*r*.77);
      final level=power*(.12+.88*math.pow(.5+.5*math.cos(a-phase),3).toDouble());
      bloom(c,p,r*.13,l.color,level*.4);
      c.drawCircle(p,r*.031,Paint()..blendMode=BlendMode.plus..color=tint(l.color,level));
    }
    bloom(c,Offset.zero,r*.31,l.color,power*.48);
    c.drawCircle(Offset.zero,r*.09,Paint()..blendMode=BlendMode.plus..color=tint(Colors.white,power*.7));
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
