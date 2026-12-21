param(
 [string]$Godot=$env:GODOT,
 [string]$Sdk=$env:ANDROID_HOME,
 [string]$Java=$env:JAVA_HOME,
 [string]$Cache="$env:LOCALAPPDATA\FoxGodot"
)
$ErrorActionPreference="Stop"
$bt="$Sdk\build-tools\35.0.0"
$api="$Sdk\platforms\android-35\android.jar"
$w=Join-Path $Cache ("stage-"+[guid]::NewGuid())
New-Item -ItemType Directory $w,"$w\classes","$w\dex"|Out-Null
function Invoke-Tool($exe){
 & $exe @args
 if($LASTEXITCODE -ne 0){throw "$exe failed: $LASTEXITCODE"}
}
function Get-Dependency($name,$url,$sha){
 $out="$Cache\$name"
 if(!(Test-Path $out)){Invoke-Tool curl.exe -fLsS --retry 3 $url -o $out}
 if((Get-FileHash $out).Hash -ne $sha){throw "$name hash mismatch"}
}
Get-Dependency tess.aar 'https://repo.maven.apache.org/maven2/com/rmtheis/tess-two/9.1.0/tess-two-9.1.0.aar' '99F307367539699E3FDDD09E0F27F24AF14655C545B7B8CCEA29277266C10AD8'
Get-Dependency eng3.traineddata 'https://raw.githubusercontent.com/tesseract-ocr/tessdata/3.04.00/eng.traineddata' 'C0515C9F1E0C79E1069FCC05C2B2F6A6841FB5E1082D695DB160333C1154F06D'
Invoke-Tool $Godot --headless --path "$PSScriptRoot/game" --import
Invoke-Tool $Godot --headless --path "$PSScriptRoot/game" --export-release Android "$w/base.apk"
Push-Location $w
try {
 Invoke-Tool tar.exe -xf "$Cache\tess.aar" classes.jar jni/arm64-v8a jni/x86_64
 Copy-Item "$PSScriptRoot/native/Bridge.java" .
 Invoke-Tool "$Java/bin/javac.exe" -encoding UTF-8 -source 8 -target 8 -bootclasspath "$api;$bt/core-lambda-stubs.jar" -cp classes.jar -d classes Bridge.java
 Invoke-Tool "$Java/bin/jar.exe" cf app.jar -C classes .
 Invoke-Tool "$Java/bin/java.exe" -cp "$bt/lib/d8.jar" com.android.tools.r8.D8 --min-api 24 --lib $api --output dex classes.jar app.jar
 Invoke-Tool python "$PSScriptRoot/package_apk.py" "$Cache/eng3.traineddata"
 Invoke-Tool "$bt/zipalign.exe" -f -P 16 4 complete.apk aligned.apk
 $key="$Cache\foxtrail.jks"
 if(!(Test-Path $key)){
   Invoke-Tool "$Java/bin/keytool.exe" -genkeypair -keystore $key -storepass android -keypass android -alias foxtrail -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=FoxTrail Android Test"
 }
 Invoke-Tool "$Java/bin/java.exe" -jar "$bt/lib/apksigner.jar" sign --ks $key --ks-pass pass:android --out signed.apk aligned.apk
 Invoke-Tool "$Java/bin/java.exe" -jar "$bt/lib/apksigner.jar" verify --verbose signed.apk
 Invoke-Tool "$bt/zipalign.exe" -c -P 16 4 signed.apk
 Copy-Item signed.apk "$PSScriptRoot/FoxTrail.apk"
} finally {Pop-Location}
