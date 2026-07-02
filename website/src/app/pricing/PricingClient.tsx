"use client";

import { motion } from "framer-motion";
import { Check, Clock, Zap } from "lucide-react";
import Link from "next/link";
import { cn } from "@/lib/utils/cn";

const tiers = [
  {
    name: "Free",
    price: 0,
    period: "/forever",
    description: "Perfect for getting started",
    features: [
      "Expense tracking with AI categorization",
      "Basic spending analytics",
      "1 financial goal",
      "Monthly reports",
      "Community support",
    ],
    highlighted: false,
    cta: "Get Started Free",
  },
  {
    name: "Monthly",
    price: 100,
    period: "/month",
    description: "Full access, cancel anytime",
    features: [
      "Everything in Free",
      "Unlimited goals with AI insights",
      "Investment portfolio tracking",
      "Trip expense management",
      "AI Financial Assistant chat",
      "PDF reports & export",
      "Priority email support",
    ],
    highlighted: true,
    cta: "Start Monthly",
  },
  {
    name: "Yearly",
    price: 1200,
    period: "/year",
    originalPrice: 1200,
    description: "Best value — save ₹200",
    features: [
      "Everything in Monthly",
      "2 months free",
      "Priority support",
      "Early access to new features",
      "Premium AI insights",
    ],
    highlighted: false,
    cta: "Go Annual",
  },
];

const containerVariants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: { staggerChildren: 0.1 },
  },
};

const itemVariants = {
  hidden: { opacity: 0, y: 20 },
  visible: { opacity: 1, y: 0, transition: { duration: 0.5 } },
};

export function PricingClient() {
  return (
    <div className="pt-24 pb-20">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-4">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-orange/10 border border-orange/20 text-sm text-orange mb-6">
            <Zap className="w-3.5 h-3.5" />
            Launch Offer — 50% OFF with code FIRSTUSER50
          </div>
          <h1 className="text-4xl sm:text-5xl font-bold tracking-tight">
            Simple,{" "}
            <span className="text-gradient">transparent pricing</span>
          </h1>
          <p className="mt-4 text-lg text-text-secondary">
            Start free. Upgrade when you need more power.
          </p>
        </div>

        <div className="flex justify-center mb-12">
          <div className="glass px-4 py-2 inline-flex items-center gap-3 text-sm">
            <Clock className="w-4 h-4 text-orange" />
            <span className="text-text-secondary">
              Launch offer:{" "}
              <span className="text-orange font-medium">50% OFF</span> first
              month with code{" "}
              <span className="font-mono text-electric-blue">
                FIRSTUSER50
              </span>
            </span>
          </div>
        </div>

        <motion.div
          variants={containerVariants}
          initial="hidden"
          animate="visible"
          className="grid grid-cols-1 md:grid-cols-3 gap-6 max-w-5xl mx-auto"
        >
          {tiers.map((tier) => (
            <motion.div
              key={tier.name}
              variants={itemVariants}
              className={cn(
                "glass p-6 sm:p-8 flex flex-col relative",
                tier.highlighted &&
                  "border-electric-blue/30 ring-1 ring-electric-blue/20"
              )}
            >
              {tier.highlighted && (
                <div className="absolute -top-3 left-1/2 -translate-x-1/2 px-4 py-1 rounded-full bg-electric-blue text-xs font-medium text-white">
                  Most Popular
                </div>
              )}

              <div className="mb-6">
                <h3 className="font-semibold text-lg mb-1">{tier.name}</h3>
                <p className="text-sm text-text-secondary mb-4">
                  {tier.description}
                </p>
                <div className="flex items-baseline gap-1">
                  <span className="text-4xl font-bold">
                    ₹{tier.price}
                  </span>
                  <span className="text-text-muted text-sm">
                    {tier.period}
                  </span>
                </div>
              </div>

              <ul className="space-y-3 mb-8 flex-1">
                {tier.features.map((f) => (
                  <li key={f} className="flex items-start gap-2 text-sm">
                    <Check className="w-4 h-4 text-mint-green mt-0.5 flex-shrink-0" />
                    <span className="text-text-secondary">{f}</span>
                  </li>
                ))}
              </ul>

              <Link
                href="/signup"
                className={cn(
                  "text-center py-3 rounded-full font-medium transition-all text-sm",
                  tier.highlighted
                    ? "bg-electric-blue text-white hover:bg-electric-blue/90 shadow-lg shadow-electric-blue/20"
                    : "border border-border-subtle text-text-primary hover:bg-card-light"
                )}
              >
                {tier.cta}
              </Link>
            </motion.div>
          ))}
        </motion.div>
      </div>
    </div>
  );
}
