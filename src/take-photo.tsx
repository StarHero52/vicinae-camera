import { closeMainWindow } from "@vicinae/api";
import { openPreview } from "./camera-lib";

export default async function TakePhoto() {
  await closeMainWindow();
  await openPreview({ photo: true });
}
