import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'fixture_assets.dart';
import 'par_layout.dart';

enum LightKind { par, sharpy, ledBar, retroWheel, blinder, miBar, miLens, pixelTube, matrix, curtainBar, laserBar }
enum ShowPattern { steady, pulse, chase, sweep }
enum FixtureEffect { followShow, steady, breathe, beat, chase, alternate, colorCycle, sweep, figureEight, prism, gobo, rgbJump, triangleRgb, pixelRainbow, pixelBounce, pixelCenter, pixelWave, matrixDiamond, matrixCross, beamFan, colorWipe, scanner, matrixLetters, warmHit, retroChase, splitColor }

bool isPixelFixture(LightKind kind)=>const [
  LightKind.ledBar,LightKind.miBar,LightKind.miLens,LightKind.pixelTube,LightKind.matrix,
  LightKind.curtainBar,LightKind.laserBar].contains(kind);
class StageLight {
  final LightKind kind;
  final double x, y, angle, size, intensity;
  final Color color;
  final bool enabled, showBody;
  final int eyes, wings;
  final double rotationSpeed;
  final bool gobo;
  final FixtureEffect effect;
  final double beamGain, beamWidth, beamSoftness, effectSpeed, motionRange;
  final bool parTriangle, fixedRgb;
  final double retroCob,retroRgb,retroCenter;
  final double parPatternAngle, parWashAngle, parWashSpread, parWashPower, parSpill;
  const StageLight({required this.kind, required this.x, required this.y,
    this.angle=0, this.size=0.55, this.intensity=0.8,
    this.color=const Color(0xff66aaff), this.enabled=true, this.showBody=true, this.eyes=4,this.wings=3,
    this.rotationSpeed=0.5,this.gobo=false,this.effect=FixtureEffect.followShow,
    this.beamGain=1.6,this.beamWidth=.8,this.beamSoftness=.55,this.effectSpeed=1,this.motionRange=35,
    this.parTriangle=false,this.fixedRgb=false,this.retroCob=1,this.retroRgb=1,this.retroCenter=1,this.parPatternAngle=0,this.parWashAngle=0,
    this.parWashSpread=.55,this.parWashPower=.55,this.parSpill=.25});
  StageLight copyWith({double? x,double? y,double? angle,double? size,
    double? intensity,Color? color,bool? enabled,bool? showBody,int? eyes,int? wings,double? rotationSpeed,bool? gobo,FixtureEffect? effect,double? beamGain,double? beamWidth,
    double? beamSoftness,double? effectSpeed,double? motionRange,
    bool? parTriangle,bool? fixedRgb,double? retroCob,double? retroRgb,double? retroCenter,double? parPatternAngle,double? parWashAngle,double? parWashSpread,double? parWashPower,double? parSpill}) => StageLight(
      kind:kind,x:x??this.x,y:y??this.y,angle:angle??this.angle,
      size:size??this.size,intensity:intensity??this.intensity,
      color:color??this.color,enabled:enabled??this.enabled,showBody:showBody??this.showBody,
      eyes:eyes??this.eyes,wings:wings??this.wings,rotationSpeed:rotationSpeed??this.rotationSpeed,gobo:gobo??this.gobo,effect:effect??this.effect,beamGain:beamGain??this.beamGain,
      beamWidth:beamWidth??this.beamWidth,beamSoftness:beamSoftness??this.beamSoftness,
      effectSpeed:effectSpeed??this.effectSpeed,motionRange:motionRange??this.motionRange,
      parTriangle:parTriangle??this.parTriangle,fixedRgb:fixedRgb??this.fixedRgb,
      retroCob:retroCob??this.retroCob,retroRgb:retroRgb??this.retroRgb,retroCenter:retroCenter??this.retroCenter,parPatternAngle:parPatternAngle??this.parPatternAngle,
      parWashAngle:parWashAngle??this.parWashAngle,parWashSpread:parWashSpread??this.parWashSpread,
      parWashPower:parWashPower??this.parWashPower,parSpill:parSpill??this.parSpill);
  Map<String,dynamic> toJson()=>{'kind':kind.name,'x':x,'y':y,'angle':angle,
    'size':size,'intensity':intensity,'color':color.toARGB32(),'enabled':enabled,'showBody':showBody,'eyes':eyes,'wings':wings,'rotationSpeed':rotationSpeed,'gobo':gobo,'effect':effect.name,'beamGain':beamGain,'beamWidth':beamWidth,
    'beamSoftness':beamSoftness,'effectSpeed':effectSpeed,'motionRange':motionRange,
    'parTriangle':parTriangle,'fixedRgb':fixedRgb,'retroCob':retroCob,'retroRgb':retroRgb,'retroCenter':retroCenter,'parPatternAngle':parPatternAngle,'parWashAngle':parWashAngle,
    'parWashSpread':parWashSpread,'parWashPower':parWashPower,'parSpill':parSpill};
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
    gobo:j['gobo'] as bool? ?? false,
    effect:FixtureEffect.values.firstWhere((e)=>e.name==j['effect'],orElse:()=>FixtureEffect.followShow),
    beamGain:((j['beamGain'] as num?)?.toDouble()??1.6).clamp(0,4).toDouble(),
    beamWidth:((j['beamWidth'] as num?)?.toDouble()??.8).clamp(.2,2).toDouble(),
    beamSoftness:((j['beamSoftness'] as num?)?.toDouble()??.55).clamp(0,1).toDouble(),
    effectSpeed:((j['effectSpeed'] as num?)?.toDouble()??1).clamp(.25,1.5).toDouble(),
    motionRange:((j['motionRange'] as num?)?.toDouble()??35).clamp(0,90).toDouble(),
    parTriangle:j['parTriangle'] as bool? ?? false,fixedRgb:j['fixedRgb'] as bool? ?? false,
    retroCob:((j['retroCob'] as num?)?.toDouble()??1).clamp(0,1).toDouble(),
    retroRgb:((j['retroRgb'] as num?)?.toDouble()??1).clamp(0,1).toDouble(),
    retroCenter:((j['retroCenter'] as num?)?.toDouble()??1).clamp(0,1).toDouble(),
    parPatternAngle:((j['parPatternAngle'] as num?)?.toDouble()??0).clamp(-180,180).toDouble(),
    parWashAngle:((j['parWashAngle'] as num?)?.toDouble()??0).clamp(-180,180).toDouble(),
    parWashSpread:((j['parWashSpread'] as num?)?.toDouble()??.55).clamp(.15,1).toDouble(),
    parWashPower:((j['parWashPower'] as num?)?.toDouble()??.55).clamp(0,1).toDouble(),
    parSpill:((j['parSpill'] as num?)?.toDouble()??.25).clamp(0,1).toDouble());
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
  double fixtureLevel(StageLight l,int index,double beat){
    final t=beat*l.effectSpeed;
    switch(l.effect){
      case FixtureEffect.followShow:return envelope(index,beat);
      case FixtureEffect.breathe:return .30+.70*(.5+.5*math.sin(t*math.pi*.45));
      case FixtureEffect.beat:return .20+.80*math.exp(-(t%1)*4);
      case FixtureEffect.warmHit:return math.pow(math.sin(math.pi*((t*.5)%1)),4).toDouble();
      case FixtureEffect.chase:return l.kind==LightKind.blinder||isPixelFixture(l.kind)?1:(t.floor()%math.max(1,lights.length)==index?1:.18);
      case FixtureEffect.alternate:return l.kind==LightKind.blinder||isPixelFixture(l.kind)?1:(.25+.75*(.5+.5*math.cos(t*math.pi+index*math.pi)));
      default:return 1;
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
      final original=lights[i];
      final t=beat*original.effectSpeed;
      const rgb=[Color(0xff00ff24),Color(0xffff1010),Color(0xff1645ff),
        Color(0xff00efff),Color(0xffb522ff),Color(0xffffba10)];
      final phase=clock.value*original.effectSpeed;
      // Distinct saturated colors at constant output, with a short smooth transition.
      final step=phase.floor();
      final blend=((phase%1-.84)/.16).clamp(0.0,1.0).toDouble();
      // An equilateral triangle repeats at 120 degrees. Use three distinct
      // orientations within that interval, keeping the same geometry and fixed lenses.
      const triangleColors=[Color(0xff00ff24),Color(0xff1645ff),Color(0xffff1010)];
      final triangleStep=(phase.floor()%3);
      final triangleProgram=original.kind==LightKind.par&&
        (original.effect==FixtureEffect.triangleRgb||
         (original.effect==FixtureEffect.rgbJump&&original.parTriangle));
      final light=triangleProgram
        ?original.copyWith(parTriangle:true,
          parPatternAngle:original.parPatternAngle+triangleStep*40.0,
          color:triangleColors[triangleStep])
        :original.effect==FixtureEffect.colorCycle
        ?original.copyWith(color:HSVColor.fromAHSV(1,(clock.value*45*original.effectSpeed+i*23)%360,.92,1).toColor())
        :original.effect==FixtureEffect.rgbJump
          ?original.copyWith(color:Color.lerp(rgb[step%rgb.length],rgb[(step+1)%rgb.length],blend)!)
          :original;
      final origin=Offset(light.x*size.width,light.y*size.height);
      // Hold each fixed triangle, then fully extinguish every emitted layer
      // before switching to the next fixed LED group. No rotation interpolation
      // or color crossfade in this program. Keep the gap visible at 30 FPS.
      final triangleBlackout=triangleProgram&&
        phase%1>=1.0-.15*original.effectSpeed;
      final power=light.enabled&&!triangleBlackout
        ?(light.intensity*master*fixtureLevel(light,i,beat)).clamp(0.0,1.0).toDouble():0.0;
      final sweeping=light.effect==FixtureEffect.sweep||light.effect==FixtureEffect.figureEight||
        (light.effect==FixtureEffect.followShow&&pattern==ShowPattern.sweep);
      final sweep=light.kind==LightKind.sharpy&&sweeping&&light.enabled
        ?light.motionRange*math.sin(t*math.pi*.25+i*.8):0.0;
      final angle=light.angle*math.pi/180;
      canvas.save();canvas.translate(origin.dx,origin.dy);canvas.rotate(angle);
      if(light.kind==LightKind.retroWheel){
        final u=size.width*light.size;
        final dst=Rect.fromCenter(center:Offset.zero,width:u*.29,height:u*.29);
        final key='wheel${light.wings}';
        canvas.save();
        canvas.rotate(light.enabled?clock.value*light.rotationSpeed*math.pi*2:0);
        if(light.showBody)sprite(canvas,key,dst);
        if(power>.002)retroWheel(canvas,size,light,power);
        canvas.restore();
        if(light.showBody)sprite(canvas,'${key}_center',dst);
        if(power>.002){
          sprite(canvas,'${key}_center_rgb',dst,color:light.color,power:power*light.retroCenter*.92);
          bloom(canvas,Offset.zero,u*.06,light.color,power*light.retroCenter*.35);
        }
      }else if(light.kind==LightKind.sharpy){
        // The head swings around its lower mechanical pivot, not around the light lens.
        final u=size.width*light.size;
        final pivot=Offset(0,u*.012);
        if(light.showBody)sprite(canvas,'sharpy_base',Rect.fromCenter(center:Offset(0,u*.055),width:u*.24,height:u*.24));
        canvas.translate(pivot.dx,pivot.dy);
        canvas.rotate(sweep*math.pi/180);
        canvas.translate(-pivot.dx,-pivot.dy);
        if(light.showBody)sprite(canvas,'sharpy_head',Rect.fromCenter(center:Offset.zero,width:u*.128,height:u*.176));
        if(power>.002){
          beam(canvas,size,light,power);
          if(light.gobo||light.effect==FixtureEffect.gobo)goboPattern(canvas,size,light,power);
        }
      }else{
        if(light.showBody)drawBody(canvas,size,light,0);
        if(power>.002){
          switch(light.kind){
            case LightKind.par:par(canvas,size,light,power);break;
            case LightKind.ledBar:pixelFixture(canvas,size,light,power,beat,i);break;
            case LightKind.blinder:blinder(canvas,size,light,power);break;
            case LightKind.miBar:case LightKind.miLens:case LightKind.pixelTube:
            case LightKind.matrix:case LightKind.curtainBar:case LightKind.laserBar:
              pixelFixture(canvas,size,light,power,beat,i);break;
            case LightKind.sharpy:case LightKind.retroWheel:break;
          }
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
  void beam(Canvas c,Size s,StageLight l,double power){
    final u=s.width*l.size;
    final length=s.height*1.6;
    final aperture=u*.040;
    final gain=power*l.beamGain;
    final spread=s.width*.026*l.beamWidth;
    final count=l.effect==FixtureEffect.prism?8:l.effect==FixtureEffect.splitColor?2:1;
    final phase=clock.value*l.effectSpeed*.8;
    for(var j=0;j<count;j++){
      c.save();
      if(l.effect==FixtureEffect.splitColor){
        c.rotate(j==0?-.022:.022);c.scale(.52,1);
      }else if(count>1){
        final a=j*math.pi*2/count+phase;
        c.rotate(math.sin(a)*.19+math.cos(a)*.012);
        c.scale(.55,.91+.09*math.cos(a));
      }
      if(l.effect==FixtureEffect.figureEight)c.scale(.75+.25*math.cos(phase*2),1);
      for(var k=0;k<7;k++){
        final f=1-k*.125;
        final a=aperture*f,b=(aperture+spread)*f;
        final path=Path()..moveTo(-a,0)..lineTo(-b,-length)..lineTo(b,-length)..lineTo(a,0)..close();
        final strength=gain*haze*(.025+.027*k)/(count>1?3.2:1);
        final beamColor=l.effect==FixtureEffect.splitColor&&j==1?HSVColor.fromColor(l.color).withHue((HSVColor.fromColor(l.color).hue+120)%360).withSaturation(1).toColor():l.color;
        final paint=Paint()..blendMode=BlendMode.plus
          ..shader=ui.Gradient.linear(Offset.zero,Offset(0,-length),[
            tint(beamColor,strength),tint(beamColor,strength*.85),
            tint(beamColor,strength*.4),tint(beamColor,0)],[0,.27,.65,1]);
        if(l.beamSoftness>.02&&k<4)paint.maskFilter=MaskFilter.blur(BlurStyle.normal,math.max(.4,aperture*l.beamSoftness*(1-k*.16)));
        c.drawPath(path,paint);
      }
      c.restore();
    }
    bloom(c,Offset.zero,aperture*3.2,l.color,gain*.36);
    c.drawCircle(Offset.zero,aperture,Paint()..blendMode=BlendMode.plus
      ..shader=ui.Gradient.radial(Offset.zero,aperture,[
        tint(Colors.white,power*.92),tint(l.color,power*.95),tint(l.color,power*.2)],[0,.52,1]));
  }
  bool parTriangleContains(Offset p,double angle){
    // Test the actual fixed LED positions against a rotated triangular group.
    final a=-angle*math.pi/180;
    final x=p.dx*math.cos(a)-p.dy*math.sin(a);
    final y=p.dx*math.sin(a)+p.dy*math.cos(a);
    const top=-105.0,bottom=52.5;
    return y>=top&&y<=bottom&&x.abs()<=(y-top)*.577350269;
  }
  void par(Canvas c,Size screen,StageLight l,double power){
    final u=screen.width*l.size;
    final unit=u*.19/320;
    final faceRadius=110*unit;
    final color=l.color;
    // Directional soft wash, independent of the LED group orientation.
    if(l.parWashPower>0&&haze>0){
      c.save();c.rotate(l.parWashAngle*math.pi/180);
      final length=screen.height*.48;
      final startWidth=faceRadius*.63;
      final endWidth=length*(.10+.36*l.parWashSpread);
      for(var k=0;k<4;k++){
        final f=1-k*.19;
        final path=Path()..moveTo(-startWidth*f,0)..lineTo(-endWidth*f,-length)
          ..quadraticBezierTo(0,-length*.99,endWidth*f,-length)
          ..lineTo(startWidth*f,0)..close();
        final amount=power*l.parWashPower*haze*(.06+k*.035);
        c.drawPath(path,Paint()..blendMode=BlendMode.plus
          ..maskFilter=MaskFilter.blur(BlurStyle.normal,math.max(1.0,faceRadius*(.7-k*.12)))
          ..shader=ui.Gradient.linear(Offset.zero,Offset(0,-length),[
            tint(color,amount),tint(color,amount*.65),tint(color,0)],[0,.28,1]));
      }
      c.restore();
    }
    // Optional localized reflection approximation, not a detected physical floor.
    if(l.parSpill>0){
      c.save();c.translate(0,faceRadius*3.0);c.scale(1,.23);
      bloom(c,Offset.zero,faceRadius*4.2,color,power*l.parSpill*.38);
      c.restore();
    }
    bloom(c,Offset.zero,faceRadius*2.2,color,power*.23);
    // Use exactly the same lens coordinates as the transparent PAR body.
    for(var i=0;i<parLensCenters.length;i++){
      final pos=parLensCenters[i];
      if(l.parTriangle&&!parTriangleContains(pos,l.parPatternAngle))continue;
      final p=pos*unit;
      final radius=10.0*unit;
      final discrete=l.fixedRgb&&!l.parTriangle;
      final component=i%3;
      final diodeColor=discrete?[const Color(0xffff1010),const Color(0xff00ff24),const Color(0xff1645ff)][component]:color;
      final channel=discrete?[color.r,color.g,color.b][component]:1.0;
      final level=power*channel*(1-.12*(pos.distance/110).clamp(0.0,1.0).toDouble());
      if(level<.008)continue;
      bloom(c,p,radius*2.8,diodeColor,level*.46);
      c.drawCircle(p,radius*.85,Paint()..blendMode=BlendMode.plus
        ..shader=ui.Gradient.radial(p,radius*.85,[
          tint(Color.lerp(diodeColor,Colors.white,.48)!,level),
          tint(diodeColor,level*.99),tint(diodeColor,level*.14)],[0,.65,1]));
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
      case LightKind.miBar:case LightKind.miLens:case LightKind.pixelTube:
      case LightKind.matrix:case LightKind.curtainBar:case LightKind.laserBar:
        sprite(c,l.kind.name,pixelBounds(s,l));break;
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
    final t=clock.value*tempo/60*l.effectSpeed;
    for(var j=0;j<cells.length;j++){
      final p=cells[j];
      final mod=l.effect==FixtureEffect.chase?(.15+.85*math.exp(-((t-j)%cells.length)*2)):
        l.effect==FixtureEffect.alternate?(.25+.75*(.5+.5*math.cos(t*math.pi+j%2*math.pi))):1.0;
      final level=power*mod;
      final lamp=l.effect==FixtureEffect.warmHit?Color.lerp(const Color(0xffff7020),const Color(0xffffe3ac),level.clamp(0.0,1.0).toDouble())!:l.color;
      bloom(c,p,unit*2.1,lamp,level*.50);
      c.drawCircle(p,unit*.36,Paint()..blendMode=BlendMode.plus
        ..shader=ui.Gradient.radial(p,unit*.36,[
          tint(Color.lerp(lamp,Colors.white,.65)!,level*.95),tint(lamp,level*.85),
          tint(lamp,level*.12)],[0,.67,1]));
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
      bloom(c,p,r*.65,l.color,power*l.retroRgb*.15);
    }
    sprite(c,'${key}_rgb',dst,color:l.color,power:power*l.retroRgb*.92);
    if(l.effect==FixtureEffect.retroChase){
      final step=clock.value*l.effectSpeed*.8;
      final sweep=math.pi*2/l.wings;
      for(var j=0;j<l.wings;j++){
        final a=j*sweep-math.pi/2+(l.wings==4?math.pi/4:0);
        final mask=Path()..moveTo(0,0)..arcTo(Rect.fromCircle(center:Offset.zero,radius:r*1.6),a-sweep/2,sweep,false)..close();
        c.save();c.clipPath(mask);
        final level=.10+.90*math.exp(-((step-j)%l.wings)*2);
        sprite(c,'${key}_cob',dst,color:const Color(0xffffc16b),power:power*l.retroCob*level);
        c.restore();
      }
    }else{
      sprite(c,'${key}_cob',dst,color:const Color(0xffffc16b),power:power*l.retroCob*.98);
    }
  }
  Rect pixelBounds(Size s,StageLight l){
    final w=l.kind==LightKind.ledBar?(s.width*(.13+.35*l.size))*1.09:s.width*l.size*(l.kind==LightKind.matrix?.34:.63);
    final ratio=switch(l.kind){
      LightKind.ledBar=>68/480,LightKind.miBar=>40/640,LightKind.miLens=>42/720,
      LightKind.pixelTube=>38/640,LightKind.matrix=>1.0,
      LightKind.curtainBar=>80/640,LightKind.laserBar=>88/640,_=>.1};
    return Rect.fromCenter(center:Offset.zero,width:w,height:w*ratio);
  }
  void pixelFixture(Canvas c,Size s,StageLight l,double power,double beat,int index){
    final b=pixelBounds(s,l);
    final cols=switch(l.kind){LightKind.miBar=>16,LightKind.miLens=>36,
      LightKind.pixelTube=>24,LightKind.matrix=>5,LightKind.curtainBar=>18,
      LightKind.laserBar=>8,_=>12};
    final rows=l.kind==LightKind.matrix?5:1;
    final frosted=l.kind==LightKind.miBar||l.kind==LightKind.pixelTube;
    final beam=l.kind==LightKind.curtainBar||l.kind==LightKind.laserBar;
    final laser=l.kind==LightKind.laserBar;
    final t=clock.value*l.effectSpeed;
    final phase=beat*l.effectSpeed;
    final e=l.effect;
    final step=b.width*.92/cols;
    final rowStep=b.height*.84/rows;
    for(var y=0;y<rows;y++)for(var x=0;x<cols;x++){
      final pos=Offset(((x+.5)/cols-.5)*b.width*.92,
        rows>1?((y+.5)/rows-.5)*b.height*.84:beam?-b.height*.19:0);
      final n=x+y*cols;
      double level=1;
      var color=l.color;
      switch(e){
        case FixtureEffect.pixelRainbow:
          color=HSVColor.fromAHSV(1,(x*360/cols+y*40-t*100)%360,.92,1).toColor();break;
        case FixtureEffect.chase:
          level=.10+.90*math.exp(-((phase*2-n)%(cols*rows))*1.2);break;
        case FixtureEffect.alternate:
          level=.18+.82*(.5+.5*math.cos(phase*math.pi+n%2*math.pi));break;
        case FixtureEffect.pixelBounce:
          final range=cols-1;
          final head=(1-(2*((t*.7)%1)-1).abs())*range;
          level=.08+.92*math.exp(-(x-head).abs()*1.1);break;
        case FixtureEffect.pixelCenter:
          final dist=(x-(cols-1)/2).abs()+(y-(rows-1)/2).abs();
          final wave=(t*.65%1)*(cols+rows)/2;
          level=.10+.90*math.exp(-(dist-wave).abs()*1.3);break;
        case FixtureEffect.colorWipe:
          color=HSVColor.fromAHSV(1,(((t*.5).floor()*85+(x<((t*.5)%1)*cols?85:0))%360).toDouble(),.95,1).toColor();break;
        case FixtureEffect.scanner:
          final head=(1-(2*((t*.65)%1)-1).abs())*(cols-1);
          level=(x-head).abs()<.8?1:0;break;
        case FixtureEffect.matrixLetters:
          const glyphs=[['01110','10001','10001','11111','10001'],['11110','10001','11110','10001','11110'],['11111','00100','00100','00100','11111']];
          level=glyphs[(t*.45).floor()%glyphs.length][y][x]=='1'?1:0;break;
        case FixtureEffect.pixelWave:
          level=.2+.8*(.5+.5*math.sin(x*.65+y*.7-t*4));break;
        case FixtureEffect.matrixDiamond:
          level=(x-2).abs()+(y-2).abs()==(t.floor()%3)?1:.12;break;
        case FixtureEffect.matrixCross:
          level=x==2||y==2?1:.12;break;
        case FixtureEffect.followShow:
          if(pattern==ShowPattern.chase)level=.15+.85*math.exp(-((phase*2-n)%(cols*rows))*1.1);
          break;
        default:break;
      }
      final k=power*level;
      if(k<.002)continue;
      if(beam&&k>.015){
        final len=s.height*.95;
        final aperture=laser?math.min(step*.09,b.height*.06):math.min(step*.25,b.height*.17);
        final spread=laser?s.width*.0007:len*math.tan((25+(l.beamWidth-.2)/1.8*35)*math.pi/360);
        final fan=e==FixtureEffect.beamFan?
          ((x-(cols-1)/2)/math.max(1,cols-1))*.8+math.sin(t*1.5)*.18:laser&&e==FixtureEffect.scanner?math.sin(t*1.25+x*.22)*.35:0.0;
        c.save();c.translate(pos.dx,pos.dy);c.rotate(fan);
        for(var j=0;j<3;j++){
          final f=1-j*.24;
          final path=Path()..moveTo(-aperture*f,0)..lineTo(-(aperture+spread)*f,-len)
            ..lineTo((aperture+spread)*f,-len)..lineTo(aperture*f,0)..close();
          final strength=k*haze*l.beamGain*(laser?.28:.045)*(1+j*.25);
          c.drawPath(path,Paint()..blendMode=BlendMode.plus
            ..shader=ui.Gradient.linear(Offset.zero,Offset(0,-len),[
              tint(color,strength),tint(color,strength*.7),tint(color,0)],[0,.4,1]));
        }
        c.restore();
      }
      if(frosted){
        final h=b.height*.62;
        final region=Rect.fromCenter(center:pos,width:step*1.04,height:h);
        c.drawRect(region,Paint()..blendMode=BlendMode.plus
          ..shader=ui.Gradient.linear(Offset(pos.dx,-h/2),Offset(pos.dx,h/2),[
            tint(color,k*.40),tint(Color.lerp(color,Colors.white,.35)!,k*.98),
            tint(color,k*.42)],[0,.46,1]));
        bloom(c,pos,math.max(step,h)*1.6,color,k*.19);
      }else{
        final radius=math.min(step*(laser?.09:.32),rows>1?rowStep*.32:b.height*.25);
        bloom(c,pos,radius*(laser?1.4:2.8),color,k*(laser?.25:.45));
        c.drawCircle(pos,radius,Paint()..blendMode=BlendMode.plus
          ..shader=ui.Gradient.radial(pos,radius,[
            tint(Color.lerp(color,Colors.white,.45)!,k),
            tint(color,k*.85),tint(color,k*.15)],[0,.65,1]));
      }
    }
  }
  void goboPattern(Canvas c,Size s,StageLight l,double power){
    // Aerial approximation of a patterned aperture: rays originate at the lens,
    // rather than drawing disconnected floating dots in front of the beam.
    final length=s.height*1.4;
    final aperture=s.width*l.size*.04;
    final phase=clock.value*l.rotationSpeed*math.pi*2;
    for(var j=0;j<6;j++){
      final a=phase+j*math.pi/3;
      final end=Offset(math.sin(a)*s.width*.075,-length*(.86+.12*math.cos(a)));
      final p=Path()..moveTo(-aperture*.17,0)..lineTo(end.dx-aperture*.36,end.dy)
        ..lineTo(end.dx+aperture*.36,end.dy)..lineTo(aperture*.17,0)..close();
      final k=power*haze*l.beamGain*.09;
      c.drawPath(p,Paint()..blendMode=BlendMode.plus
        ..shader=ui.Gradient.linear(Offset.zero,end,[tint(l.color,k),tint(l.color,k*.65),tint(l.color,0)],[0,.4,1]));
    }
  }
  @override bool shouldRepaint(covariant LightingPainter old)=>true;
}
