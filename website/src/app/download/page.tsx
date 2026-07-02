import type { Metadata } from "next";
import { DownloadClient } from "./DownloadClient";

export const metadata: Metadata = {
  title: "Download",
  description: "Download MoneyLens for your device.",
};

export default function DownloadPage() {
  return <DownloadClient />;
}
