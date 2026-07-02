"use client";

import { motion } from "framer-motion";
import {
  Users,
  CreditCard,
  TrendingUp,
  DollarSign,
  Activity,
  ArrowUp,
  ArrowDown,
} from "lucide-react";

const stats = [
  {
    label: "Total Users",
    value: "2,847",
    change: "+12.5%",
    up: true,
    icon: Users,
    gradient: "from-electric-blue to-blue-400",
  },
  {
    label: "Active Subscriptions",
    value: "1,203",
    change: "+8.2%",
    up: true,
    icon: CreditCard,
    gradient: "from-mint-green to-emerald-400",
  },
  {
    label: "Monthly Revenue",
    value: "₹1,20,300",
    change: "+15.3%",
    up: true,
    icon: DollarSign,
    gradient: "from-purple to-violet-400",
  },
  {
    label: "Churn Rate",
    value: "3.2%",
    change: "-0.8%",
    up: false,
    icon: Activity,
    gradient: "from-orange to-amber-400",
  },
];

const recentUsers = [
  { name: "Rahul Sharma", email: "rahul@example.com", plan: "Monthly", date: "2 min ago", status: "active" },
  { name: "Priya Patel", email: "priya@example.com", plan: "Yearly", date: "15 min ago", status: "active" },
  { name: "Amit Kumar", email: "amit@example.com", plan: "Free", date: "1 hour ago", status: "active" },
  { name: "Neha Singh", email: "neha@example.com", plan: "Monthly", date: "3 hours ago", status: "inactive" },
];

const containerVariants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: { staggerChildren: 0.08 },
  },
};

const itemVariants = {
  hidden: { opacity: 0, y: 20 },
  visible: { opacity: 1, y: 0, transition: { duration: 0.4 } },
};

export default function AdminPage() {
  return (
    <div>
      <div className="mb-8">
        <h1 className="text-2xl font-bold">Dashboard Overview</h1>
        <p className="text-sm text-text-secondary mt-1">
          Welcome back. Here&apos;s what&apos;s happening with MoneyLens.
        </p>
      </div>

      <motion.div
        variants={containerVariants}
        initial="hidden"
        animate="visible"
        className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 mb-8"
      >
        {stats.map((s) => {
          const Icon = s.icon;
          return (
            <motion.div key={s.label} variants={itemVariants} className="glass p-5">
              <div className="flex items-start justify-between mb-3">
                <div
                  className={`w-9 h-9 rounded-xl bg-gradient-to-br ${s.gradient} flex items-center justify-center`}
                >
                  <Icon className="w-4 h-4 text-white" />
                </div>
                <div
                  className={`flex items-center gap-0.5 text-xs font-medium ${
                    s.up ? "text-mint-green" : "text-red"
                  }`}
                >
                  {s.up ? (
                    <ArrowUp className="w-3 h-3" />
                  ) : (
                    <ArrowDown className="w-3 h-3" />
                  )}
                  {s.change}
                </div>
              </div>
              <div className="text-2xl font-bold">{s.value}</div>
              <div className="text-xs text-text-muted mt-1">{s.label}</div>
            </motion.div>
          );
        })}
      </motion.div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="glass p-5">
          <h2 className="font-semibold text-sm mb-4 flex items-center gap-2">
            <TrendingUp className="w-4 h-4 text-electric-blue" />
            Revenue (Last 6 Months)
          </h2>
          <div className="flex items-end gap-2 h-32">
            {[40, 55, 48, 70, 85, 100].map((h, i) => (
              <div key={i} className="flex-1 flex flex-col items-center gap-1">
                <motion.div
                  initial={{ height: 0 }}
                  animate={{ height: `${h}%` }}
                  transition={{ duration: 0.6, delay: i * 0.1 }}
                  className="w-full rounded-t-lg bg-gradient-to-t from-electric-blue to-purple/60"
                />
                <span className="text-[10px] text-text-muted">
                  {["Jan", "Feb", "Mar", "Apr", "May", "Jun"][i]}
                </span>
              </div>
            ))}
          </div>
        </div>

        <div className="glass p-5">
          <h2 className="font-semibold text-sm mb-4 flex items-center gap-2">
            <Users className="w-4 h-4 text-mint-green" />
            Recent Signups
          </h2>
          <div className="space-y-3">
            {recentUsers.map((u) => (
              <div
                key={u.email}
                className="flex items-center justify-between py-2 border-b border-border-subtle last:border-0"
              >
                <div className="flex items-center gap-3">
                  <div className="w-8 h-8 rounded-full bg-gradient-to-br from-electric-blue to-purple flex items-center justify-center text-xs font-bold text-white">
                    {u.name.split(" ").map((n) => n[0]).join("")}
                  </div>
                  <div>
                    <div className="text-sm font-medium">{u.name}</div>
                    <div className="text-xs text-text-muted">{u.email}</div>
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  <span className="text-xs text-text-muted">{u.plan}</span>
                  <span
                    className={`w-1.5 h-1.5 rounded-full ${
                      u.status === "active" ? "bg-mint-green" : "bg-text-muted"
                    }`}
                  />
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
