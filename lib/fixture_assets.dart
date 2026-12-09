import 'dart:ui' as ui;
import 'package:flutter_svg/flutter_svg.dart';

class FixtureAssets {
  static final Map<String,ui.Image> images={};
  static Future<void> load() async {
    for(final name in ['wheel3','wheel3_rgb','wheel3_cob','wheel4','wheel4_rgb','wheel4_cob','wheel3_center','wheel3_center_rgb','wheel4_center','wheel4_center_rgb',
      'par','sharpy_base','sharpy_head','bar','blinder2','blinder4','blinder8','miBar','miLens','pixelTube','matrix','curtainBar','laserBar']){
      final picture=await vg.loadPicture(SvgAssetLoader('assets/fixtures/$name.svg'),null);
      try{
        final scale=640.0/picture.size.longestSide;
        final recorder=ui.PictureRecorder();
        final canvas=ui.Canvas(recorder)..scale(scale);
        canvas.drawPicture(picture.picture);
        final raster=recorder.endRecording();
        try{images[name]=await raster.toImage((picture.size.width*scale).ceil(),(picture.size.height*scale).ceil());}
        finally{raster.dispose();}
      }finally{picture.picture.dispose();}
    }
  }
}
