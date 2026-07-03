import type { NextConfig } from "next";

// Set BUILD_APK=1 to produce a static export in `out/` for Capacitor.
// (Route handlers under src/app/api are temporarily moved aside by
//  scripts/build-apk.sh during the export build.)
const buildApk = process.env.BUILD_APK === "1";

const nextConfig: NextConfig = {
  output: buildApk ? "export" : "standalone",
  // Static export cannot use the Next image optimization server.
  images: buildApk ? { unoptimized: true } : undefined,
  typescript: {
    ignoreBuildErrors: true,
  },
  reactStrictMode: false,
  // trailingSlash helps Capacitor serve local files reliably on Android.
  trailingSlash: buildApk,
};

export default nextConfig;
