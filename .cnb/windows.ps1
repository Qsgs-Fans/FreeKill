# Windows x64 Runner，使用 PowerShell 7、Qt MinGW、OpenSSL 3 和 Git for Windows。
$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
function Get-SourceArchive($path, $outFile) {
    $url = "https://codeload.github.com/$path"
    $node = "$env:ProgramFiles/nodejs/node.exe"
    # 受限的服务账户可能无法用 Schannel 握手。使用 Node 自带的 OpenSSL 验证 HTTPS。
    if ($env:CNB_BUILD_ID -and (Test-Path $node)) {
        & $node --input-type=module -e '
            import { writeFile } from "node:fs/promises";
            const res = await fetch(process.argv[1], { signal: AbortSignal.timeout(60000) });
            if (!res.ok) throw new Error("HTTP " + res.status);
            await writeFile(process.argv[2], new Uint8Array(await res.arrayBuffer()));
        ' $url $outFile
        if ($LASTEXITCODE) { throw "源码下载失败 $path" }
    } else {
        Invoke-WebRequest $url -OutFile $outFile -MaximumRetryCount 3 -RetryIntervalSec 3
    }
}

if ($env:CNB_BUILD_ID) {
    # Windows Runner 的 Prepare 在 Git 检出失败时也可能返回成功。
    $head = git rev-parse HEAD
    if ($LASTEXITCODE -or $head -ne $env:CNB_COMMIT) { throw '检出的客户端版本与构建提交不一致' }
    $headers = git rev-parse HEAD:include
    if ($LASTEXITCODE -or $headers -notmatch '^[0-9a-f]{40}$') { throw '无法确定头文件版本' }
    New-Item -ItemType Directory -Path build,include -Force | Out-Null
    Get-SourceArchive "Notify-ctrl/fk_headers/tar.gz/$headers" build/headers.tar.gz
    tar -xzf build/headers.tar.gz --strip-components=1 -C include "fk_headers-$headers"
    if ($LASTEXITCODE) { throw '头文件解压失败' }
}
# 与 GitHub 的 Windows 构建保持一致，避免节点默认的 Qt 6.9.1 音频输出异常。
$qtVersion = '6.10.0'
$qtRoot = Split-Path (Split-Path $env:FK_QT)
$qt = Join-Path $qtRoot "$qtVersion/mingw_64"
$mingw = $env:FK_MINGW
$ssl = $env:OPENSSL_ROOT_DIR
$env:Path = "$mingw/bin;$qt/bin;$env:ProgramFiles/Git/bin;$env:Path"
foreach ($tool in 'cmake','swig','mingw32-make','windeployqt','sh','tar') {
    Get-Command $tool -ErrorAction Stop | Out-Null
}
foreach ($file in "$qt/bin/Qt6Core.dll","$ssl/bin/libcrypto-3-x64.dll","$ssl/bin/libssl-3-x64.dll","include/lua/lua.h") {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "缺少构建依赖 $file" }
}

cmake -S . -B build -G 'MinGW Makefiles' -DCMAKE_BUILD_TYPE=MinSizeRel "-DCMAKE_PREFIX_PATH=$qt" "-DQt6_DIR=$qt/lib/cmake/Qt6" @(
    "-DOPENSSL_ROOT_DIR=$ssl", "-DOPENSSL_INCLUDE_DIR=$ssl/include",
    "-DLIB_EAY:FILEPATH=$ssl/bin/libcrypto-3-x64.dll", "-DSSL_EAY:FILEPATH=$ssl/bin/libssl-3-x64.dll"
)
if ($LASTEXITCODE) { throw 'CMake 配置失败' }
cmake --build build --parallel 4
if ($LASTEXITCODE) { throw 'Windows 编译失败' }

$version = (Get-Content fk_ver -First 1).Trim()
if ($version -notmatch '^\d+\.\d+\.\d+$' -or ($env:CNB_BRANCH -like 'v*' -and $env:CNB_BRANCH -ne "v$version")) {
    throw '版本不匹配'
}
$dest = 'build/FreeKill-release'
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Copy-Item build/FreeKill.exe,build/libsoloud.dll,build/*.qm,lib/win/*.dll,LICENSE,waiting_tips.txt $dest
Set-Content "$dest/fk_ver" $version -Encoding ascii
Copy-Item "$ssl/bin/libcrypto-3-x64.dll","$ssl/bin/libssl-3-x64.dll" $dest
Copy-Item Fk,LunarLtk,ltk,lua,audio,fonts,image,packages -Destination $dest -Recurse -Force
foreach ($dir in 'client','server') {
    New-Item -ItemType Directory -Path "$dest/$dir" -Force | Out-Null
    Copy-Item "$dir/*.sql" "$dest/$dir"
}
windeployqt --release --force-openssl --qmldir Fk --qmldir LunarLtk --no-translations --dir $dest build/FreeKill.exe
if ($LASTEXITCODE) { throw 'Qt 部署失败' }
foreach ($dll in 'Qt6Core.dll','Qt6Qml.dll','Qt6Multimedia.dll','multimedia/ffmpegmediaplugin.dll') {
    $versionInfo = (Get-Item -LiteralPath "$dest/$dll").VersionInfo
    if ($versionInfo.FileVersionRaw.ToString(3) -ne $qtVersion) { throw "$dll 版本与 Qt $qtVersion 不符" }
}
Get-SourceArchive 'Qsgs-Fans/freekill-server-list/tar.gz/refs/heads/master' build/server-list.tar.gz
tar -xzf build/server-list.tar.gz --strip-components=1 -C $dest freekill-server-list-master/server-list.json
if ($LASTEXITCODE) { throw '服务器列表解压失败' }
if (!(Get-Content "$dest/server-list.json" -Raw | ConvertFrom-Json)) { throw '服务器列表为空' }
$archive = "build/FreeKill-v$version-windows-x64.zip"
tar -a -cf $archive --exclude=*.log --exclude=*.db -C build FreeKill-release
if ($LASTEXITCODE) { throw 'Windows 打包失败' }
$hash = (Get-FileHash $archive -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content build/SHA256SUMS "$hash  $(Split-Path $archive -Leaf)" -Encoding ascii
if ($env:CNB_BUILD_ID) {
    Set-Location build
    $archive = Split-Path $archive -Leaf
    $env:CNB_TOKEN | oras push -u cnb --password-stdin "oci.cnb.cool/$env:CNB_REPO_SLUG_LOWERCASE/windows-x64:$version-$env:CNB_COMMIT_SHORT" $archive SHA256SUMS
    if ($LASTEXITCODE) { throw '制品上传失败' }
}
