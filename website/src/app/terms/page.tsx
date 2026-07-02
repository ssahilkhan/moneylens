import type { Metadata } from "next";
import { FileText } from "lucide-react";

export const metadata: Metadata = {
  title: "Terms of Service",
  description: "MoneyLens terms of service.",
};

export default function TermsPage() {
  return (
    <div className="pt-24 pb-20">
      <div className="mx-auto max-w-3xl px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-10">
          <div className="w-12 h-12 mx-auto rounded-xl bg-gradient-to-br from-electric-blue to-purple flex items-center justify-center mb-4">
            <FileText className="w-6 h-6 text-white" />
          </div>
          <h1 className="text-3xl sm:text-4xl font-bold tracking-tight mb-2">
            Terms of Service
          </h1>
          <p className="text-sm text-text-muted">Last updated: June 2025</p>
        </div>

        <div className="glass p-8 space-y-6 text-sm text-text-secondary leading-relaxed">
          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              1. Acceptance of Terms
            </h2>
            <p>
              By using MoneyLens, you agree to these terms. If you do not agree,
              do not use the service.
            </p>
          </section>

          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              2. Description of Service
            </h2>
            <p>
              MoneyLens is a personal finance management application that helps
              users track expenses, manage investments, set goals, and receive
              AI-powered financial insights.
            </p>
          </section>

          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              3. User Responsibilities
            </h2>
            <p>
              You are responsible for maintaining the confidentiality of your
              account credentials and for all activities under your account.
            </p>
          </section>

          <section>
            <h2 className="font-semibold text-text-primary text-base mb-2">
              4. Limitation of Liability
            </h2>
            <p>
              MoneyLens is a financial tracking tool, not a financial advisor.
              We are not responsible for financial decisions made based on app
              data or AI insights.
            </p>
          </section>
        </div>
      </div>
    </div>
  );
}
