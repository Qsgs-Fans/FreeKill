# Windows x64 Runner，使用 PowerShell 7、Qt MinGW、OpenSSL 3 和 Git for Windows。
$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
if ($env:CNB_BUILD_ID) {
    # Windows Runner 的 Prepare 在 Git 检出失败时也可能返回成功。
    $head = git rev-parse HEAD
    if ($LASTEXITCODE -or $head -ne $env:CNB_COMMIT) { throw '检出的客户端版本与构建提交不一致' }
    $headers = git rev-parse HEAD:include
    if ($LASTEXITCODE -or (git -C include rev-parse HEAD) -ne $headers) { throw '头文件子模块版本不一致' }
}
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
# 与头文件子模块使用相同的 Git 网络配置，避免依赖登录用户的系统代理。
$list = 'build/server-list'
git init -q $list
if ($LASTEXITCODE) { throw '服务器列表目录初始化失败' }
git -C $list fetch --depth=1 https://github.com/Qsgs-Fans/freekill-server-list master
if ($LASTEXITCODE) { throw '服务器列表下载失败' }
git -C $list -c core.autocrlf=false checkout FETCH_HEAD -- server-list.json
if ($LASTEXITCODE) { throw '服务器列表导出失败' }
if (!(Get-Content "$list/server-list.json" -Raw | ConvertFrom-Json)) { throw '服务器列表为空' }
Copy-Item "$list/server-list.json" $dest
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
