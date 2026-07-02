import type { Metadata } from "next";
import { Eye, Heart, Shield, Sparkles } from "lucide-react";

export const metadata: Metadata = {
  title: "About",
  description: "About MoneyLens — AI-powered personal finance OS.",
};

const values = [
  {
    icon: Shield,
    title: "Security First",
    description: "Your financial data is encrypted and never shared.",
    gradient: "from-electric-blue to-blue-400",
  },
  {
    icon: Sparkles,
    title: "AI-Powered",
    description: "Smart insights that help you make better decisions.",
    gradient: "from-purple to-violet-400",
  },
  {
    icon: Heart,
    title: "Made in India",
    description: "Built for Indian users, by Indian developers.",
    gradient: "from-orange to-amber-400",
  },
];

export default function AboutPage() {
  return (
    <div className="pt-24 pb-20">
      <div className="mx-auto max-w-3xl px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-14">
          <div className="w-14 h-14 mx-auto rounded-2xl bg-gradient-to-br from-electric-blue to-purple flex items-center justify-center mb-6">
            <Eye className="w-7 h-7 text-white" />
          </div>
          <h1 className="text-4xl sm:text-5xl font-bold tracking-tight mb-4">
            About <span className="text-gradient">MoneyLens</span>
          </h1>
          <p className="text-lg text-text-secondary leading-relaxed">
            MoneyLens is your personal finance operating system — an
            AI-powered platform that helps you track expenses, manage
            investments, set goals, and make smarter financial decisions.
          </p>
        </div>

        <div className="glass p-8 mb-8">
          <h2 className="font-semibold text-lg mb-3">Our Mission</h2>
          <p className="text-sm text-text-secondary leading-relaxed">
            We believe everyone deserves to have complete control over their
            finances. MoneyLens makes this possible by combining powerful
            tracking tools with AI-driven insights, all wrapped in a beautiful,
            intuitive interface designed specifically for Indian users.
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-8">
          {values.map((v) => {
            const Icon = v.icon;
            return (
              <div key={v.title} className="glass p-6 text-center">
                <div
                  className={`w-10 h-10 mx-auto rounded-xl bg-gradient-to-br ${v.gradient} flex items-center justify-center mb-3`}
                >
                  <Icon className="w-5 h-5 text-white" />
                </div>
                <h3 className="font-medium text-sm mb-1">{v.title}</h3>
                <p className="text-xs text-text-secondary">{v.description}</p>
              </div>
            );
          })}
        </div>

        <div className="glass p-8">
          <h2 className="font-semibold text-lg mb-3">Developed by Sahil Khan</h2>
          <p className="text-sm text-text-secondary leading-relaxed">
            MoneyLens is built with passion using Flutter, with a Node.js
            backend. The app is designed to be fast, secure, and delightful to
            use every day.
          </p>
        </div>
      </div>
    </div>
  );
}
