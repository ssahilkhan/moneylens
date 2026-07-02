import type { Metadata } from "next";
import { DemoClient } from "./DemoClient";

export const metadata: Metadata = {
  title: "Live Demo",
  description: "Try MoneyLens interactive demo — add expenses, view charts, experience the dashboard.",
};

export default function DemoPage() {
  return <DemoClient />;
}
