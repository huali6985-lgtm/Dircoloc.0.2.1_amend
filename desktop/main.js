const { app, BrowserWindow, dialog } = require('electron');
const { spawn } = require('child_process');
const net = require('net');
const path = require('path');
const fs = require('fs');

let rProcess = null;
let win = null;
const port = 8765;
const host = '127.0.0.1';

function getResourceRoot() {
  // electron-builder places extraResources under process.resourcesPath
  return app.isPackaged ? process.resourcesPath : path.resolve(__dirname, '..');
}
function findBundledRscript() {
  const root = getResourceRoot();
  const candidates = [
    path.join(root, 'r-runtime', 'bin', 'Rscript.exe'),
    path.join(root, 'r-runtime', 'bin', 'x64', 'Rscript.exe'),
    path.join(root, 'r-runtime', 'bin', 'i386', 'Rscript.exe')
  ];
  return candidates.find(p => fs.existsSync(p));
}
function waitPort(p, timeoutMs=90000) {
  return new Promise((resolve, reject) => {
    const started = Date.now();
    const tick = () => {
      const s = net.connect({host, port:p});
      s.on('connect', () => { s.destroy(); resolve(); });
      s.on('error', () => {
        s.destroy();
        if (Date.now() - started > timeoutMs) reject(new Error('R/Shiny startup timed out. See the runtime log or rebuild the bundled R runtime.'));
        else setTimeout(tick, 400);
      });
    };
    tick();
  });
}
async function createWindow() {
  const root = getResourceRoot();
  const rscript = findBundledRscript();
  if (!rscript) {
    dialog.showErrorBox('DirColoc runtime missing',
      'The bundled R runtime was not found. This is a developer build, not a completed standalone installer. Rebuild using scripts/windows/build-installer.ps1.');
    app.quit();
    return;
  }
  const launchScript = app.isPackaged
    ? path.join(process.resourcesPath, 'dircoloc-app', 'desktop', 'launch.R')
    : path.join(root, 'desktop', 'launch.R');
  const logPath = path.join(app.getPath('userData'), 'dircoloc-runtime.log');
  const logStream = fs.createWriteStream(logPath, {flags:'a'});
  const env = {
    ...process.env,
    DIRCOLOC_ROOT: app.isPackaged ? path.join(process.resourcesPath, 'dircoloc-app') : root,
    R_HOME: path.join(process.resourcesPath, 'r-runtime'),
    R_LIBS_USER: path.join(process.resourcesPath, 'r-library'),
    R_ENVIRON_USER: '',
    R_PROFILE_USER: '',
    PATH: path.join(process.resourcesPath, 'r-runtime', 'bin') + path.delimiter + path.join(process.resourcesPath, 'r-runtime', 'bin', 'x64') + path.delimiter + process.env.PATH
  };
  rProcess = spawn(rscript, ['--vanilla', launchScript, String(port)], {
    cwd: env.DIRCOLOC_ROOT,
    env,
    stdio: ['ignore','pipe','pipe']
  });
  rProcess.stdout.pipe(logStream);
  rProcess.stderr.pipe(logStream);
  try {
    await waitPort(port);
    win = new BrowserWindow({
      width: 1440, height: 940, minWidth: 1050, minHeight: 700,
      title: 'DirColoc 0.2.1',
      webPreferences: { contextIsolation: true, nodeIntegration: false }
    });
    await win.loadURL(`http://${host}:${port}`);
    win.on('closed', () => { win = null; });
  } catch (e) {
    dialog.showErrorBox('DirColoc startup error', e.message + '\nRuntime log: ' + logPath);
    app.quit();
  }
}
app.whenReady().then(createWindow);
app.on('before-quit', () => {
  if (rProcess && !rProcess.killed) rProcess.kill();
});
app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
