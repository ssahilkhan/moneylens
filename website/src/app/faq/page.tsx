import type { Metadata } from "next";
import { FAQ } from "@/components/landing/FAQ";

export const metadata: Metadata = {
  title: "FAQ",
  description: "Frequently asked questions about MoneyLens.",
};

const faqSchema = {
  "@context": "https://schema.org",
  "@type": "FAQPage",
  mainEntity: [
    {
      "@type": "Question",
      name: "What is MoneyLens?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "MoneyLens is a comprehensive personal finance operating system that helps you track expenses, manage investments, set goals, plan trips, and get AI-powered financial insights.",
      },
    },
    {
      "@type": "Question",
      name: "Is MoneyLens free to use?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Yes! MoneyLens has a free plan with essential features. Premium plans unlock AI insights, investment tracking, and more starting at ₹100/month.",
      },
    },
    {
      "@type": "Question",
      name: "How does the AI categorization work?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Just type what you spent and our AI automatically categorizes it. The more you use it, the smarter it gets at understanding your spending patterns.",
      },
    },
  ],
};

export default function FAQPage() {
  return (
    <div className="pt-24">
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: JSON.stringify(faqSchema) }}
      />
      <FAQ />
    </div>
  );
}
