import type { Metadata } from "next";
import { Shield } from "lucide-react";

export const metadata: Metadata = {
  title: "Privacy Policy",
  description: "MoneyLens privacy policy — how we handle your data.",
};

export default function PrivacyPage() {
  return (
    <div className="pt-24 pb-20">
      <div className="mx-auto max-w-3xl px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-10">
          <div className="w-12 h-12 mx-auto rounded-xl bg-gradient-to-br from-electric-blue to-purple flex items-center justify-center mb-4">
            <Shield className="w-6 h-6 text-white" />
          </div>
          <h1 className="text-3xl sm:text-4xl font-bold tracking-tight mb-2">
            Privacy Policy
          </h1>
          <p className="text-sm text-text-muted">Last updated: June 2025</p>
        </div>

        <div className="glass p-8 space-y-6 text-sm text-text-secondary leading-relaxed">
          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              1. Information We Collect
            </h2>
            <p>
              We collect information you provide directly: name, email address,
              and financial data you enter (expenses, income, investments,
              goals). We also collect anonymous usage analytics to improve the
              app.
            </p>
          </section>

          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              2. How We Use Your Data
            </h2>
            <p>
              Your data is used solely to provide and improve the MoneyLens
              service. We use AI to analyze your financial patterns and provide
              insights. We never sell your personal or financial data to third
              parties.
            </p>
          </section>

          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              3. Data Security
            </h2>
            <p>
              All data is encrypted in transit (TLS/SSL) and at rest. We use
              industry-standard JWT authentication. Your financial data belongs
              to you and you can request deletion at any time.
            </p>
          </section>

          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              4. Contact
            </h2>
            <p>
              For privacy concerns, contact us at sahil@example.com.
            </p>
          </section>
        </div>
      </div>
    </div>
  );
}
