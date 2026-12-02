<!-- :
@echo off
start "" mshta.exe "%~f0"
exit /b
-->
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<meta http-equiv="X-UA-Compatible" content="IE=9" />
<title>CFLD — Установщик в папку сборок</title>
<HTA:APPLICATION ID="CFLDBuilds" BORDER="thin" SCROLL="no" SINGLEINSTANCE="yes" />
<style>
  body { font-family: "Segoe UI", sans-serif; background: #16181d; color: #e6e8ec; margin: 16px 20px; font-size: 13px; }
  h2 { margin: 0 0 4px; color: #58a6ff; font-size: 19px; }
  .sub { font-size: 12px; color: #8b949e; margin-bottom: 14px; }
  .box { background: #1e222a; border: 1px solid #303642; padding: 12px; margin-bottom: 12px; }
  label { display: block; font-weight: bold; color: #cfd6e2; margin-bottom: 6px; }
  input[type="text"] { width: 100%; box-sizing: border-box; padding: 8px 10px; background: #121418; color: #fff; border: 1px solid #3c4454; font-family: Consolas, monospace; font-size: 12px; }
  .opt-row { margin-top: 10px; font-size: 12px; color: #cfd6e2; }
  .btn-sec { background: #2d3340; color: #fff; border: 1px solid #454d5e; font-size: 12px; padding: 6px 12px; cursor: pointer; margin-top: 8px; }
  .btn-sec:hover { background: #3b4252; }
  #btnInstall { width: 100%; padding: 10px; background: #238636; color: #fff; border: 0; font-weight: bold; font-size: 14px; cursor: pointer; }
  #btnInstall:hover { background: #2ea043; }
  #btnInstall:disabled { background: #303642; color: #7d8590; cursor: default; }
  textarea { width: 100%; height: 155px; box-sizing: border-box; margin-top: 12px; background: #0d1015; color: #c9d1d9; border: 1px solid #2e3440; font-family: Consolas, monospace; font-size: 12px; padding: 8px; resize: none; }
</style>
<script>
  var ZIP_URL = "https://github.com/atillasumqait-cpu/CFLD/releases/download/v1.0/cfld.relize.1.0.zip";
  var LOCAL_ZIP = "cfld.relize.1.0.zip";
  var MC_VER = "1.21.11";
  var FAB_VER = "0.19.5";
  var JVM_ARGS = "-XX:+UnlockExperimentalVMOptions -XX:+UseG1GC -XX:G1NewSizePercent=20 -XX:G1ReservePercent=20 -XX:MaxGCPauseMillis=50 -XX:G1HeapRegionSize=16M -Dfabric.addMods=cdom";

  var fso = new ActiveXObject("Scripting.FileSystemObject");
  var sh = new ActiveXObject("WScript.Shell");
  var app = new ActiveXObject("Shell.Application");

  function log(s) {
    var t = document.getElementById("log");
    t.value += s + "\r\n";
    t.scrollTop = t.scrollHeight;
  }

  function scriptDir() {
    var p = unescape(location.pathname).replace(/^\/([A-Za-z]:)/, "$1").replace(/\//g, "\\");
    return fso.GetParentFolderName(p);
  }

  function ensureFolder(path) {
    if (!path || fso.FolderExists(path)) return;
    var parent = fso.GetParentFolderName(path);
    if (parent && !fso.FolderExists(parent)) ensureFolder(parent);
    fso.CreateFolder(path);
  }

  function defaultBuildsDir() {
    var ad = sh.ExpandEnvironmentStrings("%APPDATA%");
    if (fso.FolderExists(ad + "\\FreesmLauncher\\instances")) return ad + "\\FreesmLauncher\\instances";
    if (fso.FolderExists(ad + "\\PrismLauncher\\instances")) return ad + "\\PrismLauncher\\instances";
    if (fso.FolderExists(ad + "\\FreesmLauncher")) return ad + "\\FreesmLauncher\\instances";
    if (fso.FolderExists(ad + "\\PrismLauncher")) return ad + "\\PrismLauncher\\instances";
    return ad + "\\.minecraft";
  }

  function browseFolder() {
    var folder = app.BrowseForFolder(0, "Выберите папку сборок (например, instances или свою папку):", 0);
    if (folder && folder.Self) {
      document.getElementById("buildsDir").value = folder.Self.Path;
    }
  }

  function writeInstanceFiles(instRoot) {
    ensureFolder(instRoot);
    ensureFolder(instRoot + "\\.minecraft");

    var cfg = fso.CreateTextFile(instRoot + "\\instance.cfg", true, false);
    cfg.WriteLine("InstanceType=OneSix");
    cfg.WriteLine("name=CFLD");
    cfg.WriteLine("OverrideJavaArgs=true");
    cfg.WriteLine("JvmArgs=" + JVM_ARGS);
    cfg.Close();

    var pack = fso.CreateTextFile(instRoot + "\\mmc-pack.json", true, false);
    pack.WriteLine("{");
    pack.WriteLine('  "formatVersion": 1,');
    pack.WriteLine('  "components": [');
    pack.WriteLine('    { "uid": "net.minecraft", "version": "' + MC_VER + '" },');
    pack.WriteLine('    { "uid": "net.fabricmc.fabric-loader", "version": "' + FAB_VER + '" }');
    pack.WriteLine("  ]");
    pack.WriteLine("}");
    pack.Close();
  }

  window.onload = function() {
    window.resizeTo(610, 445);
    window.moveTo((screen.availWidth - 610) / 2, (screen.availHeight - 445) / 2);
    document.getElementById("buildsDir").value = defaultBuildsDir();
    log("Укажите папку сборок и нажмите «Установить».");
  };

  function runInstall() {
    var btn = document.getElementById("btnInstall");
    var rawDir = document.getElementById("buildsDir").value.replace(/[\\\/\s]+$/, "");
    var makeInstance = document.getElementById("makeInstance").checked;

    if (!rawDir) {
      alert("Укажите путь к папке сборок!");
      return;
    }

    btn.disabled = true;
    document.getElementById("log").value = "";

    var tmp = sh.ExpandEnvironmentStrings("%TEMP%") + "\\CFLD_Builds_Temp";
    var zip = tmp + "\\cfld.zip";
    var ext = tmp + "\\ext";

    try {
      if (fso.FolderExists(tmp)) fso.DeleteFolder(tmp, true);
      ensureFolder(ext);
      ensureFolder(rawDir);

      log("[1/3] Получение архива CFLD...");
      var ok = false;
      try {
        var curl = sh.ExpandEnvironmentStrings("%SystemRoot%") + "\\System32\\curl.exe";
        if (fso.FileExists(curl)) {
          log("[i] Загрузка через curl (~215 МБ), подождите...");
          sh.Run('"' + curl + '" -L --fail -s -o "' + zip + '" "' + ZIP_URL + '"', 0, true);
          ok = fso.FileExists(zip) && fso.GetFile(zip).Size > 1024;
          if (ok) log("[+] Архив скачан.");
        }
      } catch (e) {}
      if (!ok) try {
        var xhr = new ActiveXObject("MSXML2.XMLHTTP");
        xhr.open("GET", ZIP_URL, false);
        xhr.send();
        if (xhr.status === 200) {
          var stm = new ActiveXObject("ADODB.Stream");
          stm.Type = 1;
          stm.Open();
          stm.Write(xhr.responseBody);
          stm.SaveToFile(zip, 2);
          stm.Close();
          ok = fso.FileExists(zip) && fso.GetFile(zip).Size > 1024;
          if (ok) log("[+] Архив скачан.");
        }
      } catch (e) {}

      if (!ok) {
        var cur = scriptDir();
        if (fso.FileExists(cur + "\\" + LOCAL_ZIP)) {
          fso.CopyFile(cur + "\\" + LOCAL_ZIP, zip, true);
          ok = true;
          log("[i] Использован локальный архив: " + LOCAL_ZIP);
        } else if (fso.FileExists(cur + "\\install")) {
          fso.CopyFile(cur + "\\install", zip, true);
          ok = true;
          log("[i] Использован локальный файл: install");
        }
      }

      if (!ok) throw new Error("Не удалось скачать архив и не найден локальный файл рядом со скриптом.");

      log("[2/3] Распаковка архива...");
      app.NameSpace(ext).CopyHere(app.NameSpace(zip).Items(), 4 | 16);

      window.setTimeout(function() {
        try {
          var src = ext;
          if (fso.FolderExists(ext + "\\CFLD\\CFLD")) src = ext + "\\CFLD\\CFLD";
          else if (fso.FolderExists(ext + "\\CFLD")) src = ext + "\\CFLD";

          var baseFolder = fso.GetFileName(rawDir).toLowerCase();
          var targetRoot = (baseFolder === "instances") ? rawDir : (rawDir + "\\CFLD");

          log("[3/3] Создание структуры в: " + targetRoot);
          if (makeInstance) {
            var gameDir = targetRoot + "\\.minecraft";
            if (fso.FolderExists(gameDir)) fso.DeleteFolder(gameDir, true);
            writeInstanceFiles(targetRoot);
            fso.CopyFolder(src + "\\*", gameDir, true);
            log("[OK] Готово! Сборка и конфиги созданы в: " + targetRoot);
          } else {
            if (fso.FolderExists(targetRoot)) fso.DeleteFolder(targetRoot, true);
            ensureFolder(targetRoot);
            fso.CopyFolder(src + "\\*", targetRoot, true);
            log("[OK] Готово! Файлы скопированы в: " + targetRoot);
          }

          if (fso.FolderExists(tmp)) fso.DeleteFolder(tmp, true);
          alert("Установка завершена!\nПапка сборки: " + targetRoot);
        } catch (err2) {
          log("[-] Ошибка: " + err2.message);
          alert("Ошибка при создании файлов:\n" + err2.message);
        }
        btn.disabled = false;
      }, 1500);
    } catch (err) {
      log("[-] Ошибка: " + err.message);
      alert("Ошибка:\n" + err.message);
      btn.disabled = false;
    }
  }
</script>
</head>
<body>
  <h2>CFLD — Установщик в папку сборок</h2>
  <div class="sub">Укажите папку сборок — скрипт сам создаст внутри неё всё необходимое для сборки CFLD.</div>

  <div class="box">
    <label for="buildsDir">Путь к папке сборок:</label>
    <input type="text" id="buildsDir" />
    <button class="btn-sec" onclick="browseFolder()">Обзор...</button>

    <div class="opt-row">
      <label style="display:inline; font-weight:normal; cursor:pointer;">
        <input type="checkbox" id="makeInstance" checked />
        Создать структуру инстанса (<code>.minecraft</code>, <code>instance.cfg</code>, <code>mmc-pack.json</code>)
      </label>
    </div>
  </div>

  <button id="btnInstall" onclick="runInstall()">УСТАНОВИТЬ В УКАЗАННУЮ ПАПКУ</button>
  <textarea id="log" readonly></textarea>
</body>
</html>