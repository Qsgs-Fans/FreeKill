# Windows x64 Runner，使用 PowerShell 7、Qt MinGW、OpenSSL 3 和 Git for Windows。
$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
$qt = $env:FK_QT
$mingw = $env:FK_MINGW
$ssl = $env:OPENSSL_ROOT_DIR
$env:Path = "$mingw/bin;$qt/bin;$env:ProgramFiles/Git/bin;$env:Path"
foreach ($tool in 'cmake','swig','mingw32-make','windeployqt','sh','tar') {
    Get-Command $tool -ErrorAction Stop | Out-Null
}
foreach ($file in "$qt/bin/Qt6Core.dll","$ssl/bin/libcrypto-3-x64.dll","$ssl/bin/libssl-3-x64.dll","include/lua/lua.h") {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "缺少构建依赖 $file" }
}

cmake -S . -B build -G 'MinGW Makefiles' -DCMAKE_BUILD_TYPE=MinSizeRel "-DCMAKE_PREFIX_PATH=$qt" @(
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
Invoke-WebRequest -MaximumRetryCount 3 -RetryIntervalSec 3 'https://raw.githubusercontent.com/Qsgs-Fans/freekill-server-list/master/server-list.json' -OutFile "$dest/server-list.json"
Get-Content "$dest/server-list.json" -Raw | ConvertFrom-Json | Out-Null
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
