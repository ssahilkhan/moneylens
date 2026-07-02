import type { Metadata } from "next";
import { AuthPage } from "@/components/auth/AuthPage";

export const metadata: Metadata = {
  title: "Sign In",
  description: "Sign in to your MoneyLens account.",
};

export default function LoginPage() {
  return <AuthPage mode="login" />;
}
