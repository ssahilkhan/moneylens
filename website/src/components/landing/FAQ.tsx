"use client";

import { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import { ChevronDown } from "lucide-react";
import { cn } from "@/lib/utils/cn";

const faqs = [
  {
    question: "What is MoneyLens?",
    answer:
      "MoneyLens is a comprehensive personal finance operating system that helps you track expenses, manage investments, set goals, plan trips, and get AI-powered financial insights — all in one beautiful app.",
  },
  {
    question: "Is MoneyLens free to use?",
    answer:
      "Yes! MoneyLens has a free plan with essential features including expense tracking, basic analytics, and goal setting. Our premium plans unlock AI insights, investment tracking, trip management, and more.",
  },
  {
    question: "How does the AI categorization work?",
    answer:
      "Just type what you spent (e.g., 'Burger King lunch' or 'Swiggy order'), and our AI automatically categorizes it. The more you use it, the smarter it gets at understanding your spending patterns.",
  },
  {
    question: "Is my financial data secure?",
    answer:
      "Absolutely. All data is encrypted in transit and at rest. We use industry-standard JWT authentication and never share your financial data with third parties. Your privacy is our priority.",
  },
  {
    question: "Can I track investments in MoneyLens?",
    answer:
      "Yes! MoneyLens supports 10 investment types including stocks, mutual funds, gold, silver, crypto, real estate, fixed deposits, SIP, and more. Track your portfolio with real-time P&L and allocation charts.",
  },
  {
    question: "Does MoneyLens work for group trips?",
    answer:
      "Yes! Our trip expense manager lets you plan trips, add members, track group expenses, and automatically calculates who owes what. Perfect for friend trips and family vacations.",
  },
];

export function FAQ() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);

  return (
    <section className="relative py-20 sm:py-28">
      <div className="mx-auto max-w-3xl px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-14">
          <h2 className="text-3xl sm:text-4xl font-bold tracking-tight">
            Frequently asked{" "}
            <span className="text-gradient">questions</span>
          </h2>
        </div>

        <div className="space-y-3">
          {faqs.map((faq, i) => (
            <div key={i} className="glass overflow-hidden">
              <button
                onClick={() => setOpenIndex(openIndex === i ? null : i)}
                className="w-full flex items-center justify-between p-5 text-left hover:bg-card-light/50 transition-colors"
              >
                <span className="font-medium text-sm sm:text-base pr-4">
                  {faq.question}
                </span>
                <ChevronDown
                  className={cn(
                    "w-4 h-4 text-text-muted transition-transform duration-200 flex-shrink-0",
                    openIndex === i && "rotate-180"
                  )}
                />
              </button>
              <AnimatePresence>
                {openIndex === i && (
                  <motion.div
                    initial={{ height: 0, opacity: 0 }}
                    animate={{ height: "auto", opacity: 1 }}
                    exit={{ height: 0, opacity: 0 }}
                    transition={{ duration: 0.2 }}
                    className="overflow-hidden"
                  >
                    <p className="px-5 pb-5 text-sm text-text-secondary leading-relaxed">
                      {faq.answer}
                    </p>
                  </motion.div>
                )}
              </AnimatePresence>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
