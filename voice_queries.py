"""Add Android package-visibility declarations to Godot 4.4.1's binary manifest.

Only the two voice intents are queried. The string pool retains existing indexes.
"""
from struct import pack,unpack_from

def with_voice_queries(xml):
    p=8
    kind,header,size,count,styles,flags,start,style_start=unpack_from("<HHIIIIII",xml,p)
    assert (kind,header,styles,style_start)==(1,28,0,0) and not flags&256
    offsets=list(unpack_from(f"<{count}I",xml,p+header))
    buf=bytearray(xml[p+start:p+size])
    strings=[buf[i+2:i+2+unpack_from("<H",buf,i)[0]*2].decode("utf-16le") for i in offsets]
    def idx(s):
        if s not in strings:
            offsets.append(len(buf))
            buf.extend(pack("<H",len(s))+s.encode("utf-16le")+b"\0\0")
            strings.append(s)
        return strings.index(s)
    none=0xffffffff
    def element(name,inner=b"",value=None):
        attr=b""
        if value:
            attr=pack("<IIIHBBI",idx("http://schemas.android.com/apk/res/android"),idx("name"),idx(value),8,0,3,idx(value))
        begin=pack("<HHIIIIIHHHHHH",0x102,16,36+len(attr),1,none,none,idx(name),20,20,int(bool(attr)),0,0,0)
        end=pack("<HHIIIII",0x103,16,24,1,none,none,idx(name))
        return begin+attr+inner+end
    queries=element("queries",b"".join(element("intent",element("action",value=v)) for v in
        ("android.intent.action.TTS_SERVICE","android.speech.RecognitionService")))
    buf.extend(b"\0"*(-len(buf)%4))
    table=pack(f"<{len(offsets)}I",*offsets)
    start=header+len(table)
    pool=pack("<HHIIIIII",1,28,start+len(buf),len(offsets),0,flags&~1,start,0)+table+buf
    tail=xml[p+size:]
    i=0
    while i<len(tail):
        typ,_,length=unpack_from("<HHI",tail,i)
        if typ==0x102 and unpack_from("<I",tail,i+20)[0]==strings.index("application"):break
        assert length>0
        i+=length
    assert i<len(tail)
    body=pool+tail[:i]+queries+tail[i:]
    return xml[:4]+pack("<I",len(body)+8)+body
