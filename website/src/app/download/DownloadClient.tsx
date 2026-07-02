"use client";

import { motion } from "framer-motion";
import {
  Smartphone,
  Monitor,
  Terminal,
  Download,
  ExternalLink,
  Eye,
} from "lucide-react";
import Link from "next/link";

const platforms = [
  {
    name: "Android",
    icon: Smartphone,
    description: "APK Download",
    gradient: "from-mint-green to-emerald-400",
    note: "Latest version v2.0.0",
  },
  {
    name: "Google Play",
    icon: Download,
    description: "Coming soon",
    gradient: "from-electric-blue to-blue-400",
    note: "Under review",
  },
  {
    name: "iOS",
    icon: Monitor,
    description: "Coming soon",
    gradient: "from-purple to-violet-400",
    note: "Under development",
  },
];

const versions = [
  { version: "2.0.0", date: "June 2025", notes: "Wealth dashboard, live market data, AI insights v2" },
  { version: "1.5.0", date: "March 2025", notes: "Trip expense manager, goal tracking, AI chat" },
  { version: "1.0.0", date: "January 2025", notes: "Initial release — expense tracking, analytics" },
];

export function DownloadClient() {
  return (
    <div className="pt-24 pb-20">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-14">
          <div className="w-14 h-14 mx-auto rounded-2xl bg-gradient-to-br from-electric-blue to-purple flex items-center justify-center mb-6">
            <Eye className="w-7 h-7 text-white" />
          </div>
          <h1 className="text-4xl sm:text-5xl font-bold tracking-tight mb-4">
            Get <span className="text-gradient">MoneyLens</span>
          </h1>
          <p className="text-lg text-text-secondary">
            Available on all platforms. Start tracking your finances today.
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 max-w-3xl mx-auto mb-16">
          {platforms.map((p, i) => {
            const Icon = p.icon;
            return (
              <motion.div
                key={p.name}
                initial={{ opacity: 0, y: 20 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: i * 0.1 }}
                className="glass p-6 text-center hover:bg-card-light/80 transition-all"
              >
                <div
                  className={`w-12 h-12 mx-auto rounded-xl bg-gradient-to-br ${p.gradient} flex items-center justify-center mb-4`}
                >
                  <Icon className="w-6 h-6 text-white" />
                </div>
                <h3 className="font-semibold mb-1">{p.name}</h3>
                <p className="text-sm text-text-secondary mb-1">
                  {p.description}
                </p>
                <p className="text-xs text-text-muted">{p.note}</p>
              </motion.div>
            );
          })}
        </div>

        <div className="max-w-2xl mx-auto">
          <h2 className="text-xl font-semibold mb-6 text-center">
            Version History
          </h2>
          <div className="space-y-3">
            {versions.map((v) => (
              <div
                key={v.version}
                className="glass p-4 flex items-center justify-between"
              >
                <div>
                  <div className="font-medium text-sm">
                    v{v.version}
                  </div>
                  <div className="text-xs text-text-muted">{v.date}</div>
                  <div className="text-xs text-text-secondary mt-1">
                    {v.notes}
                  </div>
                </div>
                <ExternalLink className="w-4 h-4 text-text-muted" />
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
