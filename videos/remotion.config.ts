import fs from "node:fs";
import { Config } from "@remotion/cli/config";

const browserCandidates = [
  "/Users/josebiasneto/dev/projects/comunismopuroesimples/node_modules/.remotion/chrome-headless-shell/mac-arm64/chrome-headless-shell-mac-arm64/chrome-headless-shell",
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
];

const existingBrowser = browserCandidates.find((candidate) =>
  fs.existsSync(candidate),
);

if (existingBrowser) {
  Config.setBrowserExecutable(existingBrowser);
}

Config.setRspack(true);
Config.setVideoImageFormat("jpeg");
Config.setOverwriteOutput(true);
Config.setDefaultPremountInSeconds(2);
