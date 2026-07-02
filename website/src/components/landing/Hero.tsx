"use client";

import { useEffect, useRef, lazy, Suspense } from "react";
import Link from "next/link";
import { ArrowRight, Play, Smartphone } from "lucide-react";

const ThreeScene = lazy(() =>
  import("@/components/three/FloatingCoins").then((m) => ({ default: m.ThreeScene }))
);

export function Hero() {
  const canvasRef = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext("2d");
    if (!ctx) return;

    let animId: number;
    const particles: {
      x: number;
      y: number;
      size: number;
      speedX: number;
      speedY: number;
      opacity: number;
    }[] = [];

    const resize = () => {
      canvas.width = window.innerWidth;
      canvas.height = window.innerHeight;
    };
    resize();
    window.addEventListener("resize", resize);

    for (let i = 0; i < 50; i++) {
      particles.push({
        x: Math.random() * canvas.width,
        y: Math.random() * canvas.height,
        size: Math.random() * 2 + 0.5,
        speedX: (Math.random() - 0.5) * 0.3,
        speedY: (Math.random() - 0.5) * 0.3,
        opacity: Math.random() * 0.5 + 0.1,
      });
    }

    const animate = () => {
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      particles.forEach((p) => {
        p.x += p.speedX;
        p.y += p.speedY;
        if (p.x < 0) p.x = canvas.width;
        if (p.x > canvas.width) p.x = 0;
        if (p.y < 0) p.y = canvas.height;
        if (p.y > canvas.height) p.y = 0;
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(74, 144, 217, ${p.opacity})`;
        ctx.fill();
      });
      animId = requestAnimationFrame(animate);
    };
    animate();

    return () => {
      cancelAnimationFrame(animId);
      window.removeEventListener("resize", resize);
    };
  }, []);

  return (
    <section className="relative min-h-screen flex items-center overflow-hidden">
      <canvas
        ref={canvasRef}
        className="absolute inset-0 pointer-events-none"
      />
      <Suspense fallback={null}>
        <ThreeScene />
      </Suspense>

      <div className="absolute inset-0 bg-gradient-to-b from-electric-blue/5 via-transparent to-background pointer-events-none" />

      <div className="absolute top-1/4 -left-32 w-96 h-96 bg-electric-blue/10 rounded-full blur-3xl" />
      <div className="absolute bottom-1/4 -right-32 w-96 h-96 bg-purple/10 rounded-full blur-3xl" />

      <div className="relative mx-auto max-w-7xl px-4 sm:px-6 lg:px-8 py-32 w-full">
        <div className="max-w-3xl">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-electric-blue/10 border border-electric-blue/20 text-sm text-electric-blue mb-8">
            <span className="w-2 h-2 rounded-full bg-mint-green animate-pulse" />
            AI-Powered Finance OS — Now Available
          </div>

          <h1 className="text-4xl sm:text-5xl md:text-6xl lg:text-7xl font-bold leading-tight tracking-tight">
            Your{" "}
            <span className="text-gradient">Personal Finance</span>
            <br />
            <span className="text-gradient-green">Operating System</span>
          </h1>

          <p className="mt-6 text-lg sm:text-xl text-text-secondary leading-relaxed max-w-2xl">
            Track expenses, manage investments, set AI-powered goals, and get
            smart financial insights — all in one beautiful, intelligent
            platform. Take control of your money with India&apos;s most advanced
            personal finance app.
          </p>

          <div className="mt-10 flex flex-col sm:flex-row gap-4">
            <Link
              href="/signup"
              className="inline-flex items-center justify-center gap-2 px-8 py-3.5 rounded-full bg-electric-blue text-white font-medium hover:bg-electric-blue/90 transition-all shadow-lg shadow-electric-blue/20"
            >
              <Smartphone className="w-4 h-4" />
              Download App
              <ArrowRight className="w-4 h-4" />
            </Link>
            <Link
              href="/demo"
              className="inline-flex items-center justify-center gap-2 px-8 py-3.5 rounded-full border border-border-subtle text-text-primary font-medium hover:bg-card-light transition-all"
            >
              <Play className="w-4 h-4" />
              Watch Demo
            </Link>
          </div>

          <div className="mt-12 flex items-center gap-8 text-sm text-text-muted">
            <div className="flex items-center gap-2">
              <span className="w-1.5 h-1.5 rounded-full bg-mint-green" />
              10K+ Users
            </div>
            <div className="flex items-center gap-2">
              <span className="w-1.5 h-1.5 rounded-full bg-mint-green" />
              50K+ Expenses Tracked
            </div>
            <div className="flex items-center gap-2">
              <span className="w-1.5 h-1.5 rounded-full bg-mint-green" />
              AI-Powered
            </div>
          </div>
        </div>

        <div className="mt-16 sm:mt-20 relative">
          <div className="glass p-2 max-w-4xl mx-auto shadow-2xl shadow-electric-blue/5">
            <div className="aspect-video bg-card-dark rounded-2xl overflow-hidden flex items-center justify-center border border-border-subtle">
              <div className="text-center">
                <div className="w-16 h-16 mx-auto rounded-full bg-electric-blue/20 flex items-center justify-center mb-4">
                  <Play className="w-6 h-6 text-electric-blue ml-0.5" />
                </div>
                <p className="text-text-secondary text-sm">
                  Dashboard Preview
                </p>
              </div>
            </div>
          </div>

          <div className="absolute -bottom-4 -right-4 w-32 h-32 bg-mint-green/5 rounded-full blur-2xl pointer-events-none" />
          <div className="absolute -top-4 -left-4 w-24 h-24 bg-purple/5 rounded-full blur-2xl pointer-events-none" />
        </div>
      </div>
    </section>
  );
}
