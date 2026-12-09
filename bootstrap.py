from pathlib import Path
import subprocess, tempfile, shutil, xml.etree.ElementTree as ET
root = Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as tmp:
    project = Path(tmp)/"app"
    subprocess.run(["flutter","create","--no-pub","--platforms=android","--org","com.djlighting","--project-name","app","--android-language","kotlin",str(project)],check=True)
    shutil.copytree(project/"android",root/"android",dirs_exist_ok=True)
    shutil.copy2(project/".metadata",root/".metadata")
manifest=root/"android/app/src/main/AndroidManifest.xml"
ET.register_namespace("android","http://schemas.android.com/apk/res/android")
tree=ET.parse(manifest)
tree.getroot().find("application").set("{http://schemas.android.com/apk/res/android}label","DJ Live Lighting")
tree.write(manifest,encoding="utf-8",xml_declaration=True)
