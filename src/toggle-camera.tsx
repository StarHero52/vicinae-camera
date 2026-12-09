import { closeMainWindow, showHUD } from "@vicinae/api";
import { closePreview, isPreviewRunning, openPreview } from "./camera-lib";

export default async function ToggleCamera() {
  await closeMainWindow();
  if (await isPreviewRunning()) {
    await closePreview();
    await showHUD("Camera preview closed");
  } else {
    await openPreview();
  }
}
