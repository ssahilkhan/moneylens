"use client";

import { motion } from "framer-motion";
import { TrendingUp, Users, DollarSign, CreditCard } from "lucide-react";

const metrics = [
  {
    label: "MRR",
    value: "₹1,20,300",
    change: "+12%",
    icon: DollarSign,
    gradient: "from-electric-blue to-blue-400",
  },
  {
    label: "Active Subscribers",
    value: "1,203",
    change: "+8%",
    icon: Users,
    gradient: "from-mint-green to-emerald-400",
  },
  {
    label: "Avg. Revenue/User",
    value: "₹100",
    change: "+3%",
    icon: TrendingUp,
    gradient: "from-purple to-violet-400",
  },
  {
    label: "Plan Distribution",
    value: "42% Monthly",
    change: "58% Free",
    icon: CreditCard,
    gradient: "from-orange to-amber-400",
  },
];

const plans = [
  { name: "Free", users: 1644, revenue: 0, color: "from-card-light to-card-light" },
  { name: "Monthly (₹100)", users: 802, revenue: 80200, color: "from-electric-blue to-blue-400" },
  { name: "Yearly (₹1,200)", users: 401, revenue: 481200, color: "from-mint-green to-emerald-400" },
];

export default function SubscriptionsPage() {
  return (
    <div>
      <div className="mb-6">
        <h1 className="text-2xl font-bold">Subscriptions</h1>
        <p className="text-sm text-text-secondary mt-1">
          Manage plans, view metrics, and track revenue.
        </p>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 mb-8">
        {metrics.map((m) => {
          const Icon = m.icon;
          return (
            <motion.div
              key={m.label}
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              className="glass p-5"
            >
              <div className="flex items-start justify-between mb-3">
                <div
                  className={`w-9 h-9 rounded-xl bg-gradient-to-br ${m.gradient} flex items-center justify-center`}
                >
                  <Icon className="w-4 h-4 text-white" />
                </div>
                <span className="text-xs text-mint-green font-medium">
                  {m.change}
                </span>
              </div>
              <div className="text-2xl font-bold">{m.value}</div>
              <div className="text-xs text-text-muted mt-1">{m.label}</div>
            </motion.div>
          );
        })}
      </div>

      <div className="glass p-5">
        <h2 className="font-semibold text-sm mb-4">Plan Breakdown</h2>
        <div className="space-y-4">
          {plans.map((p) => {
            const pct = (p.users / 2847) * 100;
            return (
              <div key={p.name}>
                <div className="flex justify-between text-sm mb-1.5">
                  <span>{p.name}</span>
                  <span className="text-text-muted">
                    {p.users} users
                    {p.revenue > 0 && ` — ₹${p.revenue.toLocaleString("en-IN")}`}
                  </span>
                </div>
                <div className="h-2.5 bg-card-light rounded-full overflow-hidden">
                  <motion.div
                    initial={{ width: 0 }}
                    animate={{ width: `${pct}%` }}
                    transition={{ duration: 0.8, delay: 0.2 }}
                    className={`h-full rounded-full bg-gradient-to-r ${p.color}`}
                  />
                </div>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}
