// Fork-only (avegancafe/sol): turns the `theme` key of config.json (read
// natively, see SolTheme in DarkMode.swift) into the CSS variables declared in
// theme.palette.js. No `theme` means no overrides, so upstream colors apply.
// The accent, forced appearance and window background are handled natively.
import { Appearance } from "react-native";
import { solNative } from "lib/SolNative";
import { neutralShades } from "./theme.palette";

type Theme = {
	appearance?: "system" | "dark" | "light";
	accent?: string;
	background?: string;
	foreground?: string;
	border?: string;
	neutral?: Record<string, string>;
};

// "#RRGGBB" or "#RRGGBBAA" -> "R G B" (alpha comes from the class).
const rgb = (hex?: string) => {
	const m = /^#?([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})?$/i.exec(
		hex ?? "",
	);
	return m
		? [m[1], m[2], m[3]].map((c) => parseInt(c, 16)).join(" ")
		: undefined;
};

export function themeVariables(): Record<string, string> {
	const theme = (solNative.theme ?? {}) as Theme;
	const dark = Appearance.getColorScheme() === "dark";
	const out: Record<string, string | undefined> = {};

	// Foreground replaces the main text colors, background the "solid" ones
	// (icon tiles, overlays), on the side of the current scheme.
	const fg = rgb(theme.foreground);
	const bg = rgb(theme.background);
	if (dark) {
		out["--color-white"] = fg;
		out["--color-neutral-200"] = fg;
		out["--color-black"] = bg;
	} else {
		out["--color-black"] = fg;
		out["--color-neutral-800"] = fg;
		out["--color-white"] = bg;
	}

	if (theme.border) {
		out["--color-border-light"] = theme.border;
		out["--color-border-dark"] = theme.border;
		out["--color-border-window-dark"] = theme.border;
	}

	for (const shade of neutralShades) {
		const value = rgb(theme.neutral?.[shade]);
		if (value) out[`--color-neutral-${shade}`] = value;
	}

	return Object.fromEntries(
		Object.entries(out).filter(([, v]) => v !== undefined),
	) as Record<string, string>;
}
