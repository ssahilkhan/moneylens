import type { Metadata } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import "./globals.css";
import { Navbar } from "@/components/layout/Navbar";
import { Footer } from "@/components/layout/Footer";
import { JsonLd } from "@/components/layout/JsonLd";
import { OrganizationSchema } from "@/components/layout/OrganizationSchema";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  metadataBase: new URL("https://moneylens.app"),
  title: {
    default: "MoneyLens — Your Personal Finance Operating System",
    template: "%s | MoneyLens",
  },
  description:
    "Track expenses, manage investments, set goals, and get AI-powered financial insights — all in one place. Your complete personal finance OS.",
  keywords: [
    "personal finance",
    "expense tracker",
    "investment tracker",
    "AI finance",
    "money management",
    "Indian finance app",
    "budget tracker",
    "financial goals",
  ],
  authors: [{ name: "Sahil Khan" }],
  openGraph: {
    type: "website",
    locale: "en_IN",
    siteName: "MoneyLens",
    title: "MoneyLens — Your Personal Finance Operating System",
    description:
      "Track expenses, manage investments, set goals, and get AI-powered financial insights.",
    images: [
      {
        url: "/og-image.png",
        width: 1200,
        height: 630,
        alt: "MoneyLens Dashboard Preview",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title: "MoneyLens — Personal Finance OS",
    description:
      "AI-powered personal finance tracking with expense management, investments, goals & insights.",
  },
  robots: {
    index: true,
    follow: true,
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="en"
      className={`${geistSans.variable} ${geistMono.variable} h-full antialiased`}
    >
      <head>
        <link rel="icon" href="/favicon.ico" sizes="any" />
        <link rel="apple-touch-icon" href="/apple-touch-icon.png" />
        <meta name="theme-color" content="#0F1117" />
        <JsonLd />
        <OrganizationSchema />
      </head>
      <body className="min-h-full flex flex-col bg-background text-text-primary">
        <Navbar />
        <main className="flex-1">{children}</main>
        <Footer />
      </body>
    </html>
  );
}
