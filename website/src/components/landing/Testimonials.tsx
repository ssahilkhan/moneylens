"use client";

import { motion } from "framer-motion";
import { Quote } from "lucide-react";

const testimonials = [
  {
    name: "Rahul Sharma",
    role: "Software Engineer, Mumbai",
    content:
      "MoneyLens completely transformed how I manage my finances. The AI categorization alone saves me hours every month. The investment tracking is cherry on top.",
    avatar: "RS",
    gradient: "from-electric-blue to-blue-400",
  },
  {
    name: "Priya Patel",
    role: "Business Owner, Delhi",
    content:
      "Finally an Indian finance app that understands our needs. From daily wage tracking to goal planning, it's become indispensable for my business finances.",
    avatar: "PP",
    gradient: "from-purple to-violet-400",
  },
  {
    name: "Amit Kumar",
    role: "Doctor, Bangalore",
    content:
      "The AI insights are surprisingly accurate. It caught a subscription I was paying for months and helped me save ₹12,000/year. The trip expense splitter is genius.",
    avatar: "AK",
    gradient: "from-mint-green to-emerald-400",
  },
];

export function Testimonials() {
  return (
    <section className="relative py-20 sm:py-28">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-14">
          <h2 className="text-3xl sm:text-4xl font-bold tracking-tight">
            Loved by{" "}
            <span className="text-gradient-green">thousands of users</span>
          </h2>
          <p className="mt-4 text-text-secondary text-lg">
            Here&apos;s what our users have to say about MoneyLens.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          {testimonials.map((t, i) => (
            <motion.div
              key={t.name}
              initial={{ opacity: 0, y: 30 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ delay: i * 0.1, duration: 0.5 }}
              className="glass p-6 relative"
            >
              <Quote className="w-8 h-8 text-electric-blue/30 mb-4" />
              <p className="text-sm text-text-secondary leading-relaxed mb-6">
                &ldquo;{t.content}&rdquo;
              </p>
              <div className="flex items-center gap-3">
                <div
                  className={`w-10 h-10 rounded-full bg-gradient-to-br ${t.gradient} flex items-center justify-center text-xs font-bold text-white`}
                >
                  {t.avatar}
                </div>
                <div>
                  <div className="text-sm font-medium text-text-primary">
                    {t.name}
                  </div>
                  <div className="text-xs text-text-muted">{t.role}</div>
                </div>
              </div>
            </motion.div>
          ))}
        </div>
      </div>
    </section>
  );
}
