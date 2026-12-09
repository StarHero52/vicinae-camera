/// <reference types="@vicinae/api">

/*
 * This file is auto-generated from the extension's manifest.
 * Do not modify manually. Instead, update the `package.json` file.
 */

type ExtensionPreferences = {
  /** Mirror - Flip the preview horizontally */
	"mirror"?: boolean;

	/** Always on Top - Keep the preview window above other windows */
	"float"?: boolean;

	/** Window Width - Initial width of the preview window */
	"width"?: "320" | "480" | "720" | "1024";

	/** Photo Folder - Where photos are saved, must be inside your home folder (default: ~/Pictures/Vicinae Camera) */
	"photoDir"?: string;
}

declare type Preferences = ExtensionPreferences

declare namespace Preferences {
  /** Command: Open Camera */
	export type Camera = Omit<ExtensionPreferences, never> & {
		
	}

	/** Command: Toggle Camera Preview */
	export type ToggleCamera = Omit<ExtensionPreferences, never> & {
		
	}

	/** Command: Take Photo */
	export type TakePhoto = Omit<ExtensionPreferences, never> & {
		
	}
}

declare namespace ToolPreferences {
  
}

declare namespace Arguments {
  /** Command: Open Camera */
	export type Camera = {
		
	}

	/** Command: Toggle Camera Preview */
	export type ToggleCamera = {
		
	}

	/** Command: Take Photo */
	export type TakePhoto = {
		
	}
}