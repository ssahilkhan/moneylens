"use client";

import { useState, useCallback } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { Eye, ArrowLeft, Loader2, CheckCircle, AlertCircle } from "lucide-react";
import { loginUser, registerUser } from "@/lib/api/auth";

interface AuthPageProps {
  mode: "login" | "signup";
}

export function AuthPage({ mode }: AuthPageProps) {
  const router = useRouter();
  const isLogin = mode === "login";

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [name, setName] = useState("");
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState(false);

  const handleSubmit = useCallback(
    async (e: React.FormEvent) => {
      e.preventDefault();
      setError(null);
      setLoading(true);

      try {
        if (isLogin) {
          const res = await loginUser(email, password);
          if (res.error) {
            setError(res.error);
            return;
          }
          if (res.token) {
            localStorage.setItem("token", res.token);
          }
          setSuccess(true);
          setTimeout(() => router.push("/demo"), 1000);
        } else {
          if (!name.trim()) {
            setError("Name is required");
            return;
          }
          const res = await registerUser(name, email, password);
          if (res.error) {
            setError(res.error);
            return;
          }
          if (res.token) {
            localStorage.setItem("token", res.token);
          }
          setSuccess(true);
          setTimeout(() => router.push("/onboarding"), 1000);
        }
      } catch {
        setError("Something went wrong. Please try again.");
      } finally {
        setLoading(false);
      }
    },
    [isLogin, email, password, name, router]
  );

  if (success) {
    return (
      <div className="min-h-screen flex items-center justify-center px-4 pt-20 pb-12">
        <div className="glass p-10 text-center max-w-sm">
          <CheckCircle className="w-12 h-12 text-mint-green mx-auto mb-4" />
          <h2 className="text-xl font-bold mb-2">
            {isLogin ? "Welcome back!" : "Account created!"}
          </h2>
          <p className="text-sm text-text-secondary">
            {isLogin
              ? "Redirecting to your dashboard..."
              : "Redirecting to onboarding..."}
          </p>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen flex items-center justify-center px-4 pt-20 pb-12">
      <div className="w-full max-w-md">
        <Link
          href="/"
          className="inline-flex items-center gap-1.5 text-sm text-text-secondary hover:text-text-primary transition-colors mb-8"
        >
          <ArrowLeft className="w-4 h-4" />
          Back to home
        </Link>

        <div className="glass p-8">
          <div className="text-center mb-8">
            <div className="w-12 h-12 mx-auto rounded-xl bg-gradient-to-br from-electric-blue to-purple flex items-center justify-center mb-4">
              <Eye className="w-6 h-6 text-white" />
            </div>
            <h1 className="text-2xl font-bold">
              {isLogin ? "Welcome back" : "Create your account"}
            </h1>
            <p className="text-sm text-text-secondary mt-1">
              {isLogin
                ? "Track smarter, save better."
                : "Start your financial journey."}
            </p>
          </div>

          {error && (
            <div className="mb-6 flex items-start gap-2 p-3 rounded-xl bg-red/10 border border-red/20 text-sm text-red">
              <AlertCircle className="w-4 h-4 mt-0.5 flex-shrink-0" />
              <span>{error}</span>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            {!isLogin && (
              <div>
                <label className="text-xs text-text-muted block mb-1.5">
                  Full Name
                </label>
                <input
                  type="text"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="Your name"
                  className="w-full bg-card-light border border-border-subtle rounded-xl px-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors"
                  required
                  disabled={loading}
                />
              </div>
            )}

            <div>
              <label className="text-xs text-text-muted block mb-1.5">
                Email
              </label>
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="you@example.com"
                className="w-full bg-card-light border border-border-subtle rounded-xl px-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors"
                required
                disabled={loading}
              />
            </div>

            <div>
              <label className="text-xs text-text-muted block mb-1.5">
                Password
              </label>
              <input
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="At least 6 characters"
                className="w-full bg-card-light border border-border-subtle rounded-xl px-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors"
                required
                minLength={6}
                disabled={loading}
              />
            </div>

            <button
              type="submit"
              disabled={loading}
              className="w-full py-2.5 rounded-full bg-electric-blue text-white font-medium text-sm hover:bg-electric-blue/90 disabled:opacity-50 disabled:cursor-not-allowed transition-all flex items-center justify-center gap-2"
            >
              {loading && <Loader2 className="w-4 h-4 animate-spin" />}
              {loading
                ? isLogin
                  ? "Signing in..."
                  : "Creating account..."
                : isLogin
                ? "Sign In"
                : "Create Account"}
            </button>
          </form>

          <div className="mt-6 text-center">
            <p className="text-sm text-text-secondary">
              {isLogin ? (
                <>
                  Don&apos;t have an account?{" "}
                  <Link
                    href="/signup"
                    className="text-electric-blue hover:underline"
                  >
                    Sign Up
                  </Link>
                </>
              ) : (
                <>
                  Already have an account?{" "}
                  <Link
                    href="/login"
                    className="text-electric-blue hover:underline"
                  >
                    Sign In
                  </Link>
                </>
              )}
            </p>
          </div>

          <div className="mt-6">
            <div className="relative">
              <div className="absolute inset-0 flex items-center">
                <div className="w-full border-t border-border-subtle" />
              </div>
              <div className="relative flex justify-center text-xs">
                <span className="bg-card-dark px-2 text-text-muted">
                  or continue with
                </span>
              </div>
            </div>

            <button
              type="button"
              disabled={loading}
              className="mt-4 w-full py-2.5 rounded-full border border-border-subtle text-sm font-medium text-text-primary hover:bg-card-light disabled:opacity-50 transition-all flex items-center justify-center gap-2"
            >
              <svg className="w-4 h-4" viewBox="0 0 24 24">
                <path
                  fill="currentColor"
                  d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92a5.06 5.06 0 0 1-2.2 3.32v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.1z"
                />
                <path
                  fill="currentColor"
                  d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"
                />
                <path
                  fill="currentColor"
                  d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z"
                />
                <path
                  fill="currentColor"
                  d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"
                />
              </svg>
              Continue with Google
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
