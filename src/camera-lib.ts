import { getPreferenceValues, LocalStorage } from "@vicinae/api";
import { execFile, spawn } from "child_process";
import { existsSync } from "fs";
import { homedir } from "os";
import { join } from "path";
import { promisify } from "util";

const execFileAsync = promisify(execFile);

export interface Camera {
  id: string;
  name: string;
  model: string;
  isDefault: boolean;
}

interface Prefs {
  mirror?: boolean;
  float?: boolean;
  width?: string;
  photoDir?: string;
}

const APP_CANDIDATES = [
  join(homedir(), "Applications", "Vicinae Camera.app"),
  "/Applications/Vicinae Camera.app",
];
const BINARY = "Contents/MacOS/VicinaeCamera";
const DEFAULT_KEY = "default-camera";

export function helperApp(): string {
  const app = APP_CANDIDATES.find((p) => existsSync(join(p, BINARY)));
  if (!app) {
    throw new Error("Vicinae Camera.app not found in ~/Applications. Run helper/build.sh from the extension source.");
  }
  return app;
}

export function photoDir(): string {
  const dir = getPreferenceValues<Prefs>().photoDir?.trim();
  if (!dir) return join(homedir(), "Pictures", "Vicinae Camera");
  return dir.startsWith("~") ? join(homedir(), dir.slice(1)) : dir;
}

export async function listCameras(): Promise<Camera[]> {
  const { stdout } = await execFileAsync(join(helperApp(), BINARY), ["--list"], { timeout: 10000 });
  return JSON.parse(stdout) as Camera[];
}

export async function getDefaultCamera(): Promise<string | undefined> {
  return LocalStorage.getItem<string>(DEFAULT_KEY);
}

export async function setDefaultCamera(id: string): Promise<void> {
  await LocalStorage.setItem(DEFAULT_KEY, id);
}

export async function isPreviewRunning(): Promise<boolean> {
  try {
    await execFileAsync("pgrep", ["-x", "VicinaeCamera"]);
    return true;
  } catch {
    return false;
  }
}

export async function closePreview(): Promise<boolean> {
  try {
    await execFileAsync("pkill", ["-x", "VicinaeCamera"]);
    // give the process a moment to exit so a new instance can start
    for (let i = 0; i < 20 && (await isPreviewRunning()); i++) await new Promise((r) => setTimeout(r, 50));
    return true;
  } catch {
    return false;
  }
}

export interface OpenOptions {
  camera?: string;
  mirror?: boolean;
  photo?: boolean;
}

export async function openPreview(opts: OpenOptions = {}): Promise<void> {
  const prefs = getPreferenceValues<Prefs>();
  const app = helperApp();
  await closePreview();

  const camera = opts.camera ?? (await getDefaultCamera());
  const mirror = opts.mirror ?? prefs.mirror ?? true;
  const args: string[] = ["--width", prefs.width ?? "480", "--photo-dir", photoDir()];
  if (camera) args.push("--camera", camera);
  if (!mirror) args.push("--no-mirror");
  if (prefs.float === false) args.push("--no-float");
  if (opts.photo) args.push("--photo");

  // Launch through LaunchServices so the helper is its own "responsible" process
  // and gets its own camera permission (Vicinae.app has no camera usage key).
  const child = spawn("open", ["-n", "-a", app, "--args", ...args], { detached: true, stdio: "ignore" });
  child.unref();
}
