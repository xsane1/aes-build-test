import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'lighting.dart';
import 'fixture_assets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FixtureAssets.load();
  runApp(const LightingApp());
}
class LightingApp extends StatelessWidget{
  const LightingApp({super.key});
  @override Widget build(BuildContext context)=>MaterialApp(
    debugShowCheckedModeBanner:false,
    theme:ThemeData(useMaterial3:true,brightness:Brightness.dark,
      colorSchemeSeed:const Color(0xff70a7ff),scaffoldBackgroundColor:const Color(0xff10141c)),
    home:const Editor());
}
class Editor extends StatefulWidget{
  const Editor({super.key});
  @override State<Editor> createState()=>_EditorState();
}
class _EditorState extends State<Editor> with SingleTickerProviderStateMixin,WidgetsBindingObserver{
  final clock=ValueNotifier<double>(0);
  late final Ticker ticker;
  final picker=ImagePicker();
  ui.Image? photo;
  String? photoPath;
  List<StageLight> lights=[];
  int selected=-1;
  ShowPattern pattern=ShowPattern.sweep;
  double tempo=120,haze=.7,master=.8;
  bool playing=true,foreground=true,editing=true,busy=false;
  int lastFrame=0;
  double elapsed=0;
  StageLight? get current=>selected>=0&&selected<lights.length?lights[selected]:null;

  @override void initState(){
    super.initState();WidgetsBinding.instance.addObserver(this);
    ticker=createTicker((d){
      final us=d.inMicroseconds;
      if(us-lastFrame<33333)return;
      elapsed+=(us-lastFrame)/1000000;
      lastFrame=us;clock.value=elapsed;
    });
    _syncTicker();restore();
  }
  void _syncTicker(){
    if(playing&&foreground&&!busy){if(!ticker.isActive){lastFrame=0;ticker.start();}}
    else if(ticker.isActive){ticker.stop();}
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    foreground=state==AppLifecycleState.resumed;_syncTicker();
  }
  @override void dispose(){
    WidgetsBinding.instance.removeObserver(this);ticker.dispose();clock.dispose();photo?.dispose();super.dispose();
  }
  Future<Directory> projectDir()async{
    final dir=Directory('${(await getApplicationSupportDirectory()).path}/lighting_project');
    return dir.create(recursive:true);
  }
  Future<ui.Image> decode(File file)async{
    final bytes=await file.readAsBytes();
    final buffer=await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor=await ui.ImageDescriptor.encoded(buffer);
    ui.Codec? codec;
    try{
      final scale=math.min(1.0,2400/math.max(descriptor.width,descriptor.height));
      codec=await descriptor.instantiateCodec(targetWidth:math.max(1,(descriptor.width*scale).round()),
        targetHeight:math.max(1,(descriptor.height*scale).round()));
      return (await codec.getNextFrame()).image;
    }finally{codec?.dispose();descriptor.dispose();buffer.dispose();}
  }
  void message(String text){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));
  }
  Future<void> restore()async{
    setState(()=>busy=true);_syncTicker();
    try{
      final recovered=await picker.retrieveLostData();
      if(recovered.files?.isNotEmpty==true){
        await importFile(recovered.files!.first);return;
      }
      final dir=await projectDir();final f=File('${dir.path}/project.json');
      if(!await f.exists())return;
      final j=jsonDecode(await f.readAsString()) as Map<String,dynamic>;
      final name=j['photo'] as String?;
      final file=name==null?null:File('${dir.path}/${name.split('/').last}');
      final restored=(j['lights'] as List).take(48).map((x)=>StageLight.fromJson(Map<String,dynamic>.from(x as Map))).toList();
      final restoredPattern=ShowPattern.values.byName(j['pattern'] as String);
      final restoredTempo=(j['tempo'] as num).toDouble().clamp(60,180).toDouble();
      final restoredHaze=(j['haze'] as num).toDouble().clamp(0,1).toDouble();
      final restoredMaster=(j['master'] as num).toDouble().clamp(0,1).toDouble();
      final image=file!=null&&await file.exists()?await decode(file):null;
      if(!mounted){image?.dispose();return;}
      setState((){
        photo=image;photoPath=image==null?null:file!.path;lights=restored;
        selected=lights.isEmpty?-1:0;
        pattern=restoredPattern;tempo=restoredTempo;haze=restoredHaze;master=restoredMaster;
      });
    }catch(e){message('Saved project could not be restored.');}
    finally{if(mounted){setState(()=>busy=false);_syncTicker();}}
  }
  Future<void> importFile(XFile source)async{
    final dir=await projectDir();
    final target=File('${dir.path}/photo_${DateTime.now().microsecondsSinceEpoch}');
    if(await source.length()>35*1024*1024)throw Exception('Image exceeds 35 MB');
    await File(source.path).copy(target.path);
    ui.Image image;
    try{image=await decode(target);}catch(e){await target.delete();rethrow;}
    if(!mounted){image.dispose();return;}
    final old=photo;
    setState((){photo=image;photoPath=target.path;});
    WidgetsBinding.instance.addPostFrameCallback((_)=>old?.dispose());
  }
  Future<void> pick()async{
    if(busy)return;
    setState(()=>busy=true);_syncTicker();
    try{
      final source=await picker.pickImage(source:ImageSource.gallery);
      if(source!=null)await importFile(source);
    }catch(e){message('Could not import image. Choose a supported JPG or PNG.');}
    finally{if(mounted){setState(()=>busy=false);_syncTicker();}}
  }
  Future<void> save()async{
    if(busy||photoPath==null)return;
    setState(()=>busy=true);_syncTicker();
    try{
      final dir=await projectDir();final target=File('${dir.path}/project.json');
      final tmp=File('${dir.path}/project.tmp');
      await tmp.writeAsString(jsonEncode({'photo':photoPath!.split('/').last,
        'lights':lights.map((l)=>l.toJson()).toList(),'pattern':pattern.name,
        'tempo':tempo,'haze':haze,'master':master}),flush:true);
      await tmp.rename(target.path);
      await for(final entry in dir.list()){
        if(entry is File&&entry.path.split('/').last.startsWith('photo_')&&entry.path!=photoPath){
          try{await entry.delete();}catch(_){}
        }
      }
      message('Project saved on this device');
    }catch(e){message('Could not save project');}
    finally{if(mounted){setState(()=>busy=false);_syncTicker();}}
  }
  void add(LightKind kind){
    if(lights.length>=48){message('Maximum 48 lights in this prototype');return;}
    final i=lights.length;
    setState((){
      lights=[...lights,StageLight(kind:kind,x:.3+(i%5)*.1,y:.35+(i~/5%5)*.1,
        color:kind==LightKind.blinder?const Color(0xffffd29a):kind==LightKind.sharpy?const Color(0xfff5f5ff):kind==LightKind.laserBar?const Color(0xffff1010):const Color(0xff66aaff))];
      selected=lights.length-1;editing=true;
    });
  }
  void modify(StageLight Function(StageLight) change){
    if(current==null)return;
    setState(()=>lights=[for(var i=0;i<lights.length;i++)i==selected?change(lights[i]):lights[i]]);
  }
  void remove(){
    if(current==null)return;
    setState((){
      lights=[for(var i=0;i<lights.length;i++)if(i!=selected)lights[i]];
      selected=lights.isEmpty?-1:math.min(selected,lights.length-1);
    });
  }
  int nearest(Offset p,Size s){
    var best=-1;var distance=30.0;
    for(var i=0;i<lights.length;i++){
      final l=lights[i];final d=(p-Offset(l.x*s.width,l.y*s.height)).distance;
      if(d<distance){best=i;distance=d;}
    }return best;
  }
  void move(Offset p,Size s)=>modify((l)=>l.copyWith(
    x:(p.dx/s.width).clamp(0,1).toDouble(),y:(p.dy/s.height).clamp(0,1).toDouble()));
  String label(LightKind k)=>switch(k){LightKind.par=>'PAR',LightKind.sharpy=>'Sharpy',LightKind.ledBar=>'LED bar',LightKind.retroWheel=>'Retro Wheel',LightKind.blinder=>'Blinder',LightKind.miBar=>'MI Bar (Frost)',LightKind.miLens=>'MI Bar (36 Lens)',LightKind.pixelTube=>'RGB Pixel Tube',LightKind.matrix=>'25 Eye Matrix',LightKind.curtainBar=>'Curtain Beam Bar',LightKind.laserBar=>'8 Eye Laser Bar'};
  Widget slider(String name,double value,double min,double max,ValueChanged<double> change,{String? suffix}){
    return Row(children:[
      SizedBox(width:90,child:Text(name,style:const TextStyle(fontSize:12))),
      Expanded(child:Slider(value:value,min:min,max:max,onChanged:busy?null:change)),
      SizedBox(width:48,child:Text(suffix??value.toStringAsFixed(1),textAlign:TextAlign.end,style:const TextStyle(fontSize:12)))
    ]);
  }
  @override Widget build(BuildContext context){
    final l=current;
    return Scaffold(
      appBar:AppBar(title:const Text('DJ Live Lighting'),actions:[
        IconButton(tooltip:'Import photo',onPressed:busy?null:pick,icon:const Icon(Icons.add_photo_alternate_outlined)),
        IconButton(tooltip:'Save project',onPressed:busy||photo==null?null:save,icon:const Icon(Icons.save_outlined))
      ]),
      body:SafeArea(child:Column(children:[
        if(busy)const LinearProgressIndicator(minHeight:2),
        Expanded(flex:5,child:LayoutBuilder(builder:(context,c){
          final w=math.min(c.maxWidth-24,(c.maxHeight-12)*9/16).clamp(1.0,double.infinity).toDouble();
          final s=Size(w,w*16/9);
          return Center(child:ClipRRect(borderRadius:BorderRadius.circular(14),child:SizedBox(
            width:s.width,height:s.height,
            child:GestureDetector(behavior:HitTestBehavior.opaque,
              onTapDown:editing?(d){setState(()=>selected=nearest(d.localPosition,s));}:null,
              onPanStart:editing?(d){setState(()=>selected=nearest(d.localPosition,s));}:null,
              onPanUpdate:editing?(d){if(selected>=0)move(d.localPosition,s);}:null,
              child:CustomPaint(painter:LightingPainter(photo:photo,lights:lights,selected:selected,
                clock:clock,pattern:pattern,tempo:tempo,haze:haze,master:master,editing:editing))
            )
          )));
        })),
        Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
          IconButton.filledTonal(tooltip:playing?'Pause':'Play',onPressed:(){
            setState(()=>playing=!playing);_syncTicker();
          },icon:Icon(playing?Icons.pause:Icons.play_arrow)),
          const SizedBox(width:8),
          Expanded(child:Text(editing?'Drag a light to position it':'Auto light show',
            style:Theme.of(context).textTheme.bodySmall)),
          TextButton.icon(onPressed:()=>setState(()=>editing=!editing),
            icon:Icon(editing?Icons.visibility_outlined:Icons.edit_outlined),
            label:Text(editing?'Preview':'Edit'))
        ])),
        Expanded(flex:4,child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(16,4,16,18),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Add lighting',style:Theme.of(context).textTheme.titleMedium),
          const SizedBox(height:6),
          Wrap(spacing:8,runSpacing:4,children:[
            for(final kind in LightKind.values)OutlinedButton.icon(
              onPressed:busy?null:()=>add(kind),
              icon:Icon(switch(kind){LightKind.sharpy=>Icons.highlight,LightKind.par=>Icons.light_mode,
                LightKind.ledBar=>Icons.linear_scale,LightKind.retroWheel=>Icons.rotate_right,LightKind.blinder=>Icons.flare,LightKind.miBar=>Icons.horizontal_rule,LightKind.miLens=>Icons.linear_scale,LightKind.pixelTube=>Icons.light_mode,LightKind.matrix=>Icons.grid_on,LightKind.curtainBar=>Icons.view_column,LightKind.laserBar=>Icons.highlight}),
              label:Text(label(kind)))
          ]),
          if(lights.isNotEmpty)...[
            const SizedBox(height:8),
            SizedBox(height:42,child:ListView(scrollDirection:Axis.horizontal,children:[
              for(var i=0;i<lights.length;i++)Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(
                label:Text('${label(lights[i].kind)} ${i+1}'),selected:selected==i,
                onSelected:(_)=>setState(()=>selected=i)))
            ]))
          ],
          if(l!=null)...[
            Row(children:[Text('${label(l.kind)} controls',style:Theme.of(context).textTheme.titleSmall),
              const Spacer(),IconButton(tooltip:l.enabled?'Turn off':'Turn on',onPressed:()=>modify((x)=>x.copyWith(enabled:!x.enabled)),
                icon:Icon(l.enabled?Icons.power_settings_new:Icons.power_off)),
              IconButton(tooltip:'Delete light',onPressed:remove,icon:const Icon(Icons.delete_outline))]),
            Wrap(spacing:10,runSpacing:8,children:[
              for(final c in [const Color(0xfff5f5ff),const Color(0xff66aaff),const Color(0xffff4540),
                const Color(0xff4bff75),const Color(0xffffcb55),const Color(0xffbd65ff),const Color(0xff00d9ff),const Color(0xffff359a),const Color(0xffff8326)])
                InkWell(onTap:()=>modify((x)=>x.copyWith(color:c)),borderRadius:BorderRadius.circular(20),
                  child:Container(width:32,height:32,decoration:BoxDecoration(shape:BoxShape.circle,color:c,
                    border:Border.all(color:l.color==c?Colors.white:Colors.transparent,width:3))))
            ]),
            SwitchListTile(contentPadding:EdgeInsets.zero,dense:true,title:const Text('Full fixture body'),
              subtitle:const Text('Off = lighting effect only'),
              value:l.showBody,onChanged:busy?null:(v)=>modify((x)=>x.copyWith(showBody:v))),
            if(l.kind==LightKind.retroWheel)
              Wrap(spacing:8,children:[for(final n in [3,4])ChoiceChip(label:Text('$n wing'),
                selected:l.wings==n,onSelected:busy?null:(_)=>modify((x)=>x.copyWith(wings:n)))]),
            if(l.kind==LightKind.blinder)
              Wrap(spacing:8,children:[for(final n in [2,4,8])ChoiceChip(label:Text('$n eye'),
                selected:l.eyes==n,onSelected:busy?null:(_)=>modify((x)=>x.copyWith(eyes:n)))]),
            if(l.kind==LightKind.sharpy)
              SwitchListTile(contentPadding:EdgeInsets.zero,dense:true,title:const Text('Rotating gobo effect'),
                value:l.gobo,onChanged:busy?null:(v)=>modify((x)=>x.copyWith(gobo:v))),
            if(l.kind==LightKind.retroWheel||(l.kind==LightKind.sharpy&&l.gobo))
              slider('Rotation',l.rotationSpeed,-2,2,(v)=>modify((x)=>x.copyWith(rotationSpeed:v)),
                suffix:l.rotationSpeed==0?'Stop':l.rotationSpeed>0?'CW':'CCW'),
            const SizedBox(height:8),
            Text('Fixture effect',style:Theme.of(context).textTheme.titleSmall),
            Wrap(spacing:6,runSpacing:4,children:[
              for(final e in FixtureEffect.values.where((e)=>
                (e!=FixtureEffect.triangleRgb||l.kind==LightKind.par)&&
                (![FixtureEffect.colorWipe,FixtureEffect.scanner].contains(e)||isPixelFixture(l.kind))&&
                (e!=FixtureEffect.matrixLetters||l.kind==LightKind.matrix)&&
                (e!=FixtureEffect.warmHit||l.kind==LightKind.blinder)&&
                (e!=FixtureEffect.retroChase||l.kind==LightKind.retroWheel)&&
                (e!=FixtureEffect.splitColor||l.kind==LightKind.sharpy)&&
                (![FixtureEffect.pixelRainbow,FixtureEffect.pixelBounce,FixtureEffect.pixelCenter,FixtureEffect.pixelWave].contains(e)||isPixelFixture(l.kind))&&
                (![FixtureEffect.matrixDiamond,FixtureEffect.matrixCross].contains(e)||l.kind==LightKind.matrix)&&
                (e!=FixtureEffect.beamFan||l.kind==LightKind.laserBar||l.kind==LightKind.curtainBar)&&
                (l.kind==LightKind.sharpy||
                ![FixtureEffect.sweep,FixtureEffect.figureEight,FixtureEffect.prism,FixtureEffect.gobo].contains(e))))
                ChoiceChip(label:Text(switch(e){FixtureEffect.followShow=>'Auto show',FixtureEffect.colorCycle=>'Color cycle',
                  FixtureEffect.figureEight=>'Figure 8',FixtureEffect.rgbJump=>'Fast RGB',FixtureEffect.triangleRgb=>'Triangle RGB',FixtureEffect.pixelRainbow=>'Rainbow',FixtureEffect.pixelBounce=>'Bounce',FixtureEffect.pixelCenter=>'Center out',FixtureEffect.pixelWave=>'Wave',FixtureEffect.matrixDiamond=>'Diamond',FixtureEffect.matrixCross=>'Cross',FixtureEffect.beamFan=>'Beam fan',FixtureEffect.colorWipe=>'Colour wipe',FixtureEffect.scanner=>'Scanner',FixtureEffect.matrixLetters=>'Letters',FixtureEffect.warmHit=>'Warm hit',FixtureEffect.retroChase=>'COB chase',FixtureEffect.splitColor=>'Split colour',_=>e.name}),selected:l.effect==e,
                  onSelected:busy?null:(_)=>modify((x)=>x.copyWith(effect:e,
                    parTriangle:e==FixtureEffect.triangleRgb?true:null)))
            ]),
            slider('Effect speed',l.effectSpeed,.25,1.5,(v)=>modify((x)=>x.copyWith(effectSpeed:v)),
              suffix:'${l.effectSpeed.toStringAsFixed(2)}x'),
            if(l.kind==LightKind.retroWheel)...[
              slider('Amber COB',l.retroCob,0,1,(v)=>modify((x)=>x.copyWith(retroCob:v)),suffix:'${(l.retroCob*100).round()}%'),
              slider('Wing RGB',l.retroRgb,0,1,(v)=>modify((x)=>x.copyWith(retroRgb:v)),suffix:'${(l.retroRgb*100).round()}%'),
              slider('Center light',l.retroCenter,0,1,(v)=>modify((x)=>x.copyWith(retroCenter:v)),suffix:'${(l.retroCenter*100).round()}%')
            ],
            if(l.kind==LightKind.par)...[
              if(!l.parTriangle)SwitchListTile(contentPadding:EdgeInsets.zero,dense:true,title:const Text('Separate RGB LEDs'),subtitle:const Text('18 red, 18 green, 18 blue fixed emitters'),value:l.fixedRgb,onChanged:busy?null:(v)=>modify((x)=>x.copyWith(fixedRgb:v))),
              const SizedBox(height:8),
              Text('PAR LED pattern',style:Theme.of(context).textTheme.titleSmall),
              Wrap(spacing:8,children:[
                ChoiceChip(label:const Text('All LEDs'),selected:!l.parTriangle,
                  onSelected:busy?null:(_)=>modify((x)=>x.copyWith(parTriangle:false,
                    effect:x.effect==FixtureEffect.triangleRgb?FixtureEffect.rgbJump:null))),
                ChoiceChip(label:const Text('Triangle'),selected:l.parTriangle,
                  onSelected:busy?null:(_)=>modify((x)=>x.copyWith(parTriangle:true)))
              ]),
              if(l.parTriangle&&(l.effect==FixtureEffect.triangleRgb||l.effect==FixtureEffect.rgbJump))
                const Padding(padding:EdgeInsets.symmetric(vertical:6),child:Text('Green ON → OFF → Blue ON → OFF → Red ON → OFF. Three fixed, equal-size LED groups at different angles. No spinning or color mixing.',style:TextStyle(fontSize:12,color:Colors.white70))),
              if(l.parTriangle)
                slider('LED angle',l.parPatternAngle,-180,180,(v)=>modify((x)=>x.copyWith(parPatternAngle:v)),
                  suffix:'${l.parPatternAngle.round()}°'),
              slider('Wash angle',l.parWashAngle,-180,180,(v)=>modify((x)=>x.copyWith(parWashAngle:v)),
                suffix:'${l.parWashAngle.round()}°'),
              slider('Wash spread',l.parWashSpread,.15,1,(v)=>modify((x)=>x.copyWith(parWashSpread:v)),
                suffix:'${(l.parWashSpread*100).round()}%'),
              slider('Wash glow',l.parWashPower,0,1,(v)=>modify((x)=>x.copyWith(parWashPower:v)),
                suffix:'${(l.parWashPower*100).round()}%'),
              slider('Reflection',l.parSpill,0,1,(v)=>modify((x)=>x.copyWith(parSpill:v)),
                suffix:'${(l.parSpill*100).round()}%')
            ],
            if(l.kind==LightKind.curtainBar||l.kind==LightKind.laserBar)...[
              slider('Beam glow',l.beamGain,0,4,(v)=>modify((x)=>x.copyWith(beamGain:v)),suffix:'${(l.beamGain*100).round()}%'),
              if(l.kind==LightKind.curtainBar)
                slider('Beam width',l.beamWidth,.2,2,(v)=>modify((x)=>x.copyWith(beamWidth:v)))
            ],
            if(l.kind==LightKind.sharpy)...[
              slider('Beam glow',l.beamGain,0,4,(v)=>modify((x)=>x.copyWith(beamGain:v)),suffix:'${(l.beamGain*100).round()}%'),
              slider('Beam width',l.beamWidth,.2,2,(v)=>modify((x)=>x.copyWith(beamWidth:v))),
              slider('Soft edge',l.beamSoftness,0,1,(v)=>modify((x)=>x.copyWith(beamSoftness:v)),suffix:'${(l.beamSoftness*100).round()}%'),
              slider('Sweep range',l.motionRange,0,90,(v)=>modify((x)=>x.copyWith(motionRange:v)),suffix:'${l.motionRange.round()}°')
            ],
            slider('Angle',l.angle,-180,180,(v)=>modify((x)=>x.copyWith(angle:v)),suffix:'${l.angle.round()}°'),
            slider('Size',l.size,.15,1,(v)=>modify((x)=>x.copyWith(size:v)),suffix:'${(l.size*100).round()}%'),
            slider('Intensity',l.intensity,0,1,(v)=>modify((x)=>x.copyWith(intensity:v)),suffix:'${(l.intensity*100).round()}%'),
          ],
          const Divider(),
          Text('Auto show',style:Theme.of(context).textTheme.titleMedium),
          Wrap(spacing:6,children:[for(final p in ShowPattern.values)ChoiceChip(
            label:Text(p.name),selected:pattern==p,onSelected:(_)=>setState(()=>pattern=p))]),
          slider('Tempo',tempo,60,180,(v)=>setState(()=>tempo=v),suffix:'${tempo.round()}'),
          slider('Beam haze',haze,0,1,(v)=>setState(()=>haze=v),suffix:'${(haze*100).round()}%'),
          slider('Master',master,0,1,(v)=>setState(()=>master=v),suffix:'${(master*100).round()}%'),
          const Text('Auto mode only • simulated beat • saved locally',style:TextStyle(color:Colors.white54,fontSize:11))
        ])))
      ]))
    );
  }
}
