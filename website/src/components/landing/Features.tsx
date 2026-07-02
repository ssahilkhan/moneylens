"use client";

import { motion } from "framer-motion";
import {
  Wallet,
  TrendingUp,
  Target,
  Plane,
  Sparkles,
  BarChart3,
  PiggyBank,
  Shield,
  Users,
  Calendar,
  LineChart,
  Bot,
} from "lucide-react";

const features = [
  {
    icon: Wallet,
    title: "Income Management",
    description:
      "Track multiple income sources, salary history, and daily wage calculations with smart analytics.",
    gradient: "from-electric-blue to-blue-400",
    stats: "Multiple income types supported",
  },
  {
    icon: TrendingUp,
    title: "Expense Tracking",
    description:
      "AI-powered auto-categorization. Just type what you spent and let AI figure out the category.",
    gradient: "from-mint-green to-emerald-400",
    stats: "AI auto-categorization",
  },
  {
    icon: PiggyBank,
    title: "Investment Portfolio",
    description:
      "Track stocks, mutual funds, gold, crypto, real estate, and more. Real-time P&L and allocation charts.",
    gradient: "from-purple to-violet-400",
    stats: "10 investment types",
  },
  {
    icon: Target,
    title: "Goal Tracking",
    description:
      "Set financial goals with AI-powered insights. Get motivational feedback and countdown timers.",
    gradient: "from-orange to-amber-400",
    stats: "AI-powered insights",
  },
  {
    icon: Plane,
    title: "Trip Expense Manager",
    description:
      "Plan trips, split bills, track who owes what. Built-in settlement calculator for group trips.",
    gradient: "from-electric-blue to-cyan-400",
    stats: "Smart bill splitting",
  },
  {
    icon: Bot,
    title: "AI Financial Assistant",
    description:
      "Chat with AI about your finances. Get spending analysis, saving tips, and personalized advice.",
    gradient: "from-purple to-pink-400",
    stats: "24/7 AI chat support",
  },
  {
    icon: BarChart3,
    title: "Smart Analytics",
    description:
      "Beautiful charts and graphs showing spending patterns, income trends, and savings insights.",
    gradient: "from-mint-green to-teal-400",
    stats: "Visual spending insights",
  },
  {
    icon: LineChart,
    title: "Live Market Data",
    description:
      "Real-time gold, silver, forex, and stock prices with interactive sparkline charts.",
    gradient: "from-orange to-red-400",
    stats: "15-min auto refresh",
  },
  {
    icon: Calendar,
    title: "Financial Calendar",
    description:
      "Visual calendar showing income days, expenses, and net profit/loss for each day of the month.",
    gradient: "from-electric-blue to-indigo-400",
    stats: "Daily profit tracking",
  },
  {
    icon: Users,
    title: "Family Finance",
    description:
      "Manage finances together with family members. Shared goals, group expenses, and collective insights.",
    gradient: "from-purple to-fuchsia-400",
    stats: "Coming soon",
  },
  {
    icon: Shield,
    title: "Emergency Fund",
    description:
      "Build and track your emergency fund. Get AI recommendations based on your monthly expenses.",
    gradient: "from-mint-green to-green-400",
    stats: "Smart recommendations",
  },
  {
    icon: Sparkles,
    title: "AI Insights",
    description:
      "Get personalized financial insights, spending alerts, and smart saving recommendations daily.",
    gradient: "from-pink to-rose-400",
    stats: "Daily personalized tips",
  },
];

const containerVariants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: { staggerChildren: 0.08 },
  },
};

const itemVariants = {
  hidden: { opacity: 0, y: 30 },
  visible: {
    opacity: 1,
    y: 0,
    transition: { duration: 0.5, ease: "easeOut" as const },
  },
};

export function Features() {
  return (
    <section id="features" className="relative py-24 sm:py-32">
      <div className="absolute inset-0 bg-gradient-to-b from-background via-electric-blue/3 to-background pointer-events-none" />

      <div className="relative mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold tracking-tight">
            Everything you need to{" "}
            <span className="text-gradient">master your money</span>
          </h2>
          <p className="mt-4 text-text-secondary text-lg">
            From expense tracking to AI-powered insights — MoneyLens is the only
            finance app you&apos;ll ever need.
          </p>
        </div>

        <motion.div
          variants={containerVariants}
          initial="hidden"
          whileInView="visible"
          viewport={{ once: true, margin: "-50px" }}
          className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4"
        >
          {features.map((feature) => {
            const Icon = feature.icon;
            return (
              <motion.div
                key={feature.title}
                variants={itemVariants}
                className="glass p-6 hover:bg-card-light/80 transition-all duration-300 group cursor-default"
              >
                <div
                  className={`w-10 h-10 rounded-xl bg-gradient-to-br ${feature.gradient} flex items-center justify-center mb-4`}
                >
                  <Icon className="w-5 h-5 text-white" />
                </div>
                <h3 className="font-semibold text-lg mb-2 text-text-primary">
                  {feature.title}
                </h3>
                <p className="text-sm text-text-secondary leading-relaxed mb-4">
                  {feature.description}
                </p>
                <div className="flex items-center gap-1.5">
                  <span className="w-1.5 h-1.5 rounded-full bg-mint-green" />
                  <span className="text-xs text-text-muted">
                    {feature.stats}
                  </span>
                </div>
              </motion.div>
            );
          })}
        </motion.div>
      </div>
    </section>
  );
}
