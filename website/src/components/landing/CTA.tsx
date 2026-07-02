"use client";

import Link from "next/link";
import { motion } from "framer-motion";
import { ArrowRight, Sparkles } from "lucide-react";

export function CTA() {
  return (
    <section className="relative py-24">
      <div className="absolute inset-0 bg-gradient-to-b from-background via-electric-blue/5 to-background pointer-events-none" />

      <motion.div
        initial={{ opacity: 0, scale: 0.95 }}
        whileInView={{ opacity: 1, scale: 1 }}
        viewport={{ once: true }}
        className="relative mx-auto max-w-4xl px-4 sm:px-6 lg:px-8"
      >
        <div className="glass p-10 sm:p-16 text-center relative overflow-hidden">
          <div className="absolute top-0 right-0 w-64 h-64 bg-electric-blue/10 rounded-full blur-3xl -translate-y-1/2 translate-x-1/2 pointer-events-none" />
          <div className="absolute bottom-0 left-0 w-48 h-48 bg-mint-green/10 rounded-full blur-3xl translate-y-1/2 -translate-x-1/2 pointer-events-none" />

          <Sparkles className="w-10 h-10 text-electric-blue mx-auto mb-6" />
          <h2 className="text-3xl sm:text-4xl font-bold tracking-tight mb-4">
            Ready to take control of{" "}
            <span className="text-gradient">your finances</span>?
          </h2>
          <p className="text-text-secondary text-lg max-w-xl mx-auto mb-8">
            Join thousands of users who&apos;ve transformed their financial life
            with MoneyLens. Start free, upgrade when you need more.
          </p>
          <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
            <Link
              href="/signup"
              className="inline-flex items-center gap-2 px-8 py-3.5 rounded-full bg-electric-blue text-white font-medium hover:bg-electric-blue/90 transition-all shadow-lg shadow-electric-blue/20"
            >
              Get Started Free
              <ArrowRight className="w-4 h-4" />
            </Link>
            <Link
              href="/pricing"
              className="inline-flex items-center gap-2 px-8 py-3.5 rounded-full border border-border-subtle text-text-primary font-medium hover:bg-card-light transition-all"
            >
              View Pricing
            </Link>
          </div>
          <p className="mt-4 text-xs text-text-muted">
            No credit card required. Free forever plan available.
          </p>
        </div>
      </motion.div>
    </section>
  );
}
