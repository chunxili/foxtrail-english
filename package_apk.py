from voice_queries import with_voice_queries
from pathlib import Path
import sys, zipfile
with zipfile.ZipFile("base.apk") as source, zipfile.ZipFile("complete.apk","w",zipfile.ZIP_DEFLATED) as target:
    assert "classes2.dex" not in source.namelist()
    for entry in source.infolist():
        if not entry.filename.startswith("META-INF/"):
            content=source.read(entry)
            target.writestr(entry,with_voice_queries(content) if entry.filename=="AndroidManifest.xml" else content)
    target.write("dex/classes.dex","classes2.dex")
    for lib in Path("jni").glob("*/*.so"):
        target.write(lib,"lib/"+lib.parent.name+"/"+lib.name,compress_type=zipfile.ZIP_STORED)
    target.write(sys.argv[1],"assets/eng.traineddata")
with zipfile.ZipFile("complete.apk") as apk:
    assert apk.testzip() is None
    assert len([x for x in apk.namelist() if x.endswith(".ctex")])>=60
