import { Action, ActionPanel, closeMainWindow, Icon, List, open, showToast, Toast } from "@vicinae/api";
import { useEffect, useState } from "react";
import {
  Camera,
  closePreview,
  getDefaultCamera,
  isPreviewRunning,
  listCameras,
  openPreview,
  OpenOptions,
  photoDir,
  setDefaultCamera,
} from "./camera-lib";

function iconFor(cam: Camera) {
  const n = `${cam.name} ${cam.model}`.toLowerCase();
  if (n.includes("desk view")) return Icon.AppWindowGrid2x2;
  if (n.includes("iphone") || n.includes("ipad")) return Icon.Mobile;
  if (n.includes("macbook") || n.includes("facetime") || n.includes("built-in")) return Icon.Monitor;
  return Icon.Camera;
}

export default function CameraCommand() {
  const [cameras, setCameras] = useState<Camera[]>();
  const [defaultId, setDefaultId] = useState<string>();
  const [running, setRunning] = useState(false);
  const [error, setError] = useState<string>();

  const refresh = async () => {
    try {
      const [cams, def, run] = await Promise.all([listCameras(), getDefaultCamera(), isPreviewRunning()]);
      setCameras(cams);
      setDefaultId(def ?? cams.find((c) => c.isDefault)?.id);
      setRunning(run);
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
      setCameras([]);
    }
  };

  useEffect(() => {
    refresh();
  }, []);

  const launch = async (opts: OpenOptions) => {
    try {
      await openPreview(opts);
      await closeMainWindow();
    } catch (e) {
      showToast({ style: Toast.Style.Failure, title: "Could not open camera", message: String(e) });
    }
  };

  if (error) {
    return (
      <List>
        <List.EmptyView icon={Icon.Warning} title="Camera helper missing" description={error} />
      </List>
    );
  }

  const sorted = [...(cameras ?? [])].sort((a, b) => Number(b.id === defaultId) - Number(a.id === defaultId));

  return (
    <List isLoading={cameras === undefined} searchBarPlaceholder="Search cameras…">
      <List.Section title="Cameras">
        {sorted.map((cam) => (
          <List.Item
            key={cam.id}
            title={cam.name}
            subtitle={cam.model !== cam.name ? cam.model : undefined}
            icon={iconFor(cam)}
            accessories={cam.id === defaultId ? [{ tag: "Default" }] : []}
            actions={
              <ActionPanel>
                <Action title="Open Preview" icon={Icon.Eye} onAction={() => launch({ camera: cam.id })} />
                <Action
                  title="Take Photo"
                  icon={Icon.Camera}
                  shortcut={{ modifiers: ["cmd"], key: "p" }}
                  onAction={() => launch({ camera: cam.id, photo: true })}
                />
                <Action
                  title="Open Preview (Not Mirrored)"
                  icon={Icon.ArrowsExpand}
                  shortcut={{ modifiers: ["cmd", "shift"], key: "m" }}
                  onAction={() => launch({ camera: cam.id, mirror: false })}
                />
                <Action
                  title="Set as Default Camera"
                  icon={Icon.Star}
                  shortcut={{ modifiers: ["cmd"], key: "d" }}
                  onAction={async () => {
                    await setDefaultCamera(cam.id);
                    setDefaultId(cam.id);
                    showToast({ title: `${cam.name} is now the default camera` });
                  }}
                />
                {running && (
                  <Action
                    title="Close Preview"
                    icon={Icon.XMarkCircle}
                    shortcut={{ modifiers: ["cmd"], key: "w" }}
                    onAction={async () => {
                      await closePreview();
                      setRunning(false);
                      showToast({ title: "Preview closed" });
                    }}
                  />
                )}
                <Action
                  title="Open Photos Folder"
                  icon={Icon.Folder}
                  shortcut={{ modifiers: ["cmd"], key: "o" }}
                  onAction={() => open(photoDir())}
                />
                <Action
                  title="Refresh"
                  icon={Icon.ArrowClockwise}
                  shortcut={{ modifiers: ["cmd"], key: "r" }}
                  onAction={refresh}
                />
              </ActionPanel>
            }
          />
        ))}
      </List.Section>
    </List>
  );
}
