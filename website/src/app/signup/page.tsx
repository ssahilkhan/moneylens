import type { Metadata } from "next";
import { AuthPage } from "@/components/auth/AuthPage";

export const metadata: Metadata = {
  title: "Create Account",
  description: "Create your free MoneyLens account.",
};

export default function SignupPage() {
  return <AuthPage mode="signup" />;
}
