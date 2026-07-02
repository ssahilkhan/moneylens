import type { Metadata } from "next";
import { Mail, MessageSquare, Globe } from "lucide-react";
import Link from "next/link";

export const metadata: Metadata = {
  title: "Contact",
  description: "Get in touch with the MoneyLens team.",
};

const contacts = [
  {
    icon: Mail,
    label: "Email",
    value: "sahil@example.com",
    href: "mailto:sahil@example.com",
    gradient: "from-electric-blue to-blue-400",
  },
  {
    icon: MessageSquare,
    label: "GitHub",
    value: "@ssahilkhan",
    href: "https://github.com/ssahilkhan",
    gradient: "from-purple to-violet-400",
  },
  {
    icon: Globe,
    label: "Portfolio",
    value: "sahilkhan.dev",
    href: "https://sahilkhan.dev",
    gradient: "from-mint-green to-emerald-400",
  },
];

export default function ContactPage() {
  return (
    <div className="pt-24 pb-20">
      <div className="mx-auto max-w-3xl px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-14">
          <h1 className="text-4xl sm:text-5xl font-bold tracking-tight mb-4">
            Get in <span className="text-gradient">touch</span>
          </h1>
          <p className="text-lg text-text-secondary">
            Have questions or feedback? We&apos;d love to hear from you.
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-12">
          {contacts.map((c) => {
            const Icon = c.icon;
            return (
              <Link
                key={c.label}
                href={c.href}
                className="glass p-6 text-center hover:bg-card-light/80 transition-all group"
              >
                <div
                  className={`w-10 h-10 mx-auto rounded-xl bg-gradient-to-br ${c.gradient} flex items-center justify-center mb-3`}
                >
                  <Icon className="w-5 h-5 text-white" />
                </div>
                <h3 className="font-medium text-sm mb-1">{c.label}</h3>
                <p className="text-xs text-text-secondary group-hover:text-text-primary transition-colors">
                  {c.value}
                </p>
              </Link>
            );
          })}
        </div>
      </div>
    </div>
  );
}
