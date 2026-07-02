"use client";

import { useState } from "react";
import { motion } from "framer-motion";
import { Tag, Copy, Check, Plus } from "lucide-react";

const initialCoupons = [
  {
    code: "FIRSTUSER50",
    discount: "50%",
    type: "percentage",
    used: 47,
    max: 100,
    status: "active",
    expires: "2025-07-31",
  },
  {
    code: "WELCOME10",
    discount: "₹10",
    type: "flat",
    used: 182,
    max: 500,
    status: "active",
    expires: "2025-12-31",
  },
  {
    code: "DIWALI2025",
    discount: "25%",
    type: "percentage",
    used: 100,
    max: 100,
    status: "expired",
    expires: "2025-01-15",
  },
];

export default function CouponsPage() {
  const [coupons, setCoupons] = useState(initialCoupons);
  const [copied, setCopied] = useState<string | null>(null);

  const copyCode = (code: string) => {
    navigator.clipboard.writeText(code);
    setCopied(code);
    setTimeout(() => setCopied(null), 2000);
  };

  return (
    <div>
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold">Coupons</h1>
          <p className="text-sm text-text-secondary mt-1">
            Manage discount codes and promotions.
          </p>
        </div>
        <button className="flex items-center gap-2 px-4 py-2.5 rounded-full bg-electric-blue text-white text-sm font-medium hover:bg-electric-blue/90 transition-all">
          <Plus className="w-4 h-4" />
          New Coupon
        </button>
      </div>

      <div className="space-y-3">
        {coupons.map((c, i) => {
          const usedPct = (c.used / c.max) * 100;
          return (
            <motion.div
              key={c.code}
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: i * 0.05 }}
              className="glass p-5"
            >
              <div className="flex items-start justify-between mb-4">
                <div className="flex items-center gap-3">
                  <div className="w-9 h-9 rounded-xl bg-gradient-to-br from-orange to-amber-400 flex items-center justify-center">
                    <Tag className="w-4 h-4 text-white" />
                  </div>
                  <div>
                    <div className="flex items-center gap-2">
                      <code className="font-mono text-sm font-bold text-electric-blue bg-electric-blue/10 px-2 py-0.5 rounded">
                        {c.code}
                      </code>
                      <button
                        onClick={() => copyCode(c.code)}
                        className="p-1 text-text-muted hover:text-text-primary transition-colors"
                      >
                        {copied === c.code ? (
                          <Check className="w-3.5 h-3.5 text-mint-green" />
                        ) : (
                          <Copy className="w-3.5 h-3.5" />
                        )}
                      </button>
                    </div>
                    <div className="text-xs text-text-muted mt-1">
                      Expires {c.expires}
                    </div>
                  </div>
                </div>
                <div className="text-right">
                  <div className="font-bold text-lg">{c.discount} OFF</div>
                  <span
                    className={`text-xs px-2 py-0.5 rounded-full ${
                      c.status === "active"
                        ? "bg-mint-green/10 text-mint-green"
                        : "bg-red/10 text-red"
                    }`}
                  >
                    {c.status}
                  </span>
                </div>
              </div>

              <div>
                <div className="flex justify-between text-xs text-text-muted mb-1">
                  <span>
                    Used: {c.used}/{c.max}
                  </span>
                  <span>{usedPct.toFixed(0)}%</span>
                </div>
                <div className="h-2 bg-card-light rounded-full overflow-hidden">
                  <motion.div
                    initial={{ width: 0 }}
                    animate={{ width: `${usedPct}%` }}
                    className="h-full rounded-full bg-gradient-to-r from-orange to-red"
                  />
                </div>
              </div>
            </motion.div>
          );
        })}
      </div>
    </div>
  );
}
