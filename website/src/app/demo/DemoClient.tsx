"use client";

import { useState } from "react";
import { motion } from "framer-motion";
import { Plus, TrendingUp, Wallet, PieChart as PieChartIcon } from "lucide-react";

const categories = ["Food", "Travel", "Shopping", "Bills", "Entertainment", "Healthcare"];

interface ExpenseItem {
  id: number;
  category: string;
  amount: number;
  note: string;
}

const categoryEmojis: Record<string, string> = {
  Food: "🍔",
  Travel: "✈️",
  Shopping: "🛍️",
  Bills: "📄",
  Entertainment: "🎬",
  Healthcare: "🏥",
};

export function DemoClient() {
  const [expenses, setExpenses] = useState<ExpenseItem[]>([
    { id: 1, category: "Food", amount: 450, note: "Lunch" },
    { id: 2, category: "Travel", amount: 200, note: "Auto ride" },
    { id: 3, category: "Shopping", amount: 1200, note: "New shirt" },
  ]);
  const [category, setCategory] = useState("Food");
  const [amount, setAmount] = useState("");
  const [note, setNote] = useState("");

  const totalSpent = expenses.reduce((sum, e) => sum + e.amount, 0);
  const byCategory = expenses.reduce<Record<string, number>>((acc, e) => {
    acc[e.category] = (acc[e.category] || 0) + e.amount;
    return acc;
  }, {});

  const addExpense = () => {
    if (!amount || isNaN(Number(amount)) || Number(amount) <= 0) return;
    setExpenses([
      ...expenses,
      {
        id: Date.now(),
        category,
        amount: Number(amount),
        note: note || category,
      },
    ]);
    setAmount("");
    setNote("");
  };

  return (
    <div className="pt-24 pb-20">
      <div className="mx-auto max-w-5xl px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-12">
          <h1 className="text-4xl sm:text-5xl font-bold tracking-tight mb-4">
            Interactive{" "}
            <span className="text-gradient-green">Live Demo</span>
          </h1>
          <p className="text-lg text-text-secondary">
            Add sample expenses and see your dashboard update in real-time. No
            signup required.
          </p>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
          <div className="glass p-6">
            <h2 className="font-semibold mb-4 flex items-center gap-2">
              <Plus className="w-4 h-4 text-mint-green" />
              Add Expense
            </h2>
            <div className="space-y-4">
              <div>
                <label className="text-xs text-text-muted block mb-1.5">
                  Category
                </label>
                <div className="flex flex-wrap gap-2">
                  {categories.map((c) => (
                    <button
                      key={c}
                      onClick={() => setCategory(c)}
                      className={`px-3 py-1.5 rounded-full text-xs font-medium transition-all ${
                        category === c
                          ? "bg-electric-blue text-white"
                          : "bg-card-light text-text-secondary hover:bg-card-light/80"
                      }`}
                    >
                      {c}
                    </button>
                  ))}
                </div>
              </div>
              <div>
                <label className="text-xs text-text-muted block mb-1.5">
                  Amount (₹)
                </label>
                <input
                  type="number"
                  value={amount}
                  onChange={(e) => setAmount(e.target.value)}
                  placeholder="e.g. 450"
                  className="w-full bg-card-light border border-border-subtle rounded-xl px-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors"
                />
              </div>
              <div>
                <label className="text-xs text-text-muted block mb-1.5">
                  Note
                </label>
                <input
                  type="text"
                  value={note}
                  onChange={(e) => setNote(e.target.value)}
                  placeholder="e.g. Burger King lunch"
                  className="w-full bg-card-light border border-border-subtle rounded-xl px-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors"
                />
              </div>
              <button
                onClick={addExpense}
                className="w-full py-2.5 rounded-full bg-electric-blue text-white font-medium text-sm hover:bg-electric-blue/90 transition-all"
              >
                Add Expense
              </button>
            </div>
          </div>

          <div className="glass p-6">
            <h2 className="font-semibold mb-4 flex items-center gap-2">
              <Wallet className="w-4 h-4 text-electric-blue" />
              Overview
            </h2>
            <div className="text-3xl font-bold text-gradient mb-6">
              ₹{totalSpent.toLocaleString("en-IN")}
            </div>
            <div className="space-y-2">
              {expenses.map((e) => (
                <motion.div
                  key={e.id}
                  initial={{ opacity: 0, x: -10 }}
                  animate={{ opacity: 1, x: 0 }}
                  className="flex items-center justify-between bg-card-light rounded-xl px-4 py-2.5"
                >
                  <div className="flex items-center gap-2">
                    <span>{categoryEmojis[e.category] || "💰"}</span>
                    <span className="text-sm">{e.note}</span>
                    <span className="text-xs text-text-muted">
                      {e.category}
                    </span>
                  </div>
                  <span className="text-sm font-medium">₹{e.amount}</span>
                </motion.div>
              ))}
            </div>
          </div>

          <div className="glass p-6">
            <h2 className="font-semibold mb-4 flex items-center gap-2">
              <PieChartIcon className="w-4 h-4 text-purple" />
              Category Breakdown
            </h2>
            <div className="space-y-3">
              {Object.entries(byCategory).map(([cat, amt]) => {
                const pct = ((amt / totalSpent) * 100).toFixed(1);
                return (
                  <div key={cat}>
                    <div className="flex justify-between text-sm mb-1">
                      <span className="text-text-secondary">{cat}</span>
                      <span>
                        ₹{amt} ({pct}%)
                      </span>
                    </div>
                    <div className="h-2 bg-card-light rounded-full overflow-hidden">
                      <motion.div
                        initial={{ width: 0 }}
                        animate={{ width: `${pct}%` }}
                        className="h-full bg-gradient-to-r from-electric-blue to-purple rounded-full"
                      />
                    </div>
                  </div>
                );
              })}
              {Object.keys(byCategory).length === 0 && (
                <p className="text-sm text-text-muted text-center py-8">
                  Add some expenses to see the breakdown
                </p>
              )}
            </div>
          </div>

          <div className="glass p-6">
            <h2 className="font-semibold mb-4 flex items-center gap-2">
              <TrendingUp className="w-4 h-4 text-mint-green" />
              Quick Stats
            </h2>
            <div className="grid grid-cols-2 gap-4">
              <div className="bg-card-light rounded-xl p-4 text-center">
                <div className="text-2xl font-bold text-mint-green">
                  {expenses.length}
                </div>
                <div className="text-xs text-text-muted mt-1">
                  Transactions
                </div>
              </div>
              <div className="bg-card-light rounded-xl p-4 text-center">
                <div className="text-2xl font-bold text-electric-blue">
                  ₹{(totalSpent / Math.max(expenses.length, 1)).toFixed(0)}
                </div>
                <div className="text-xs text-text-muted mt-1">Avg/Expense</div>
              </div>
              <div className="bg-card-light rounded-xl p-4 text-center col-span-2">
                <div className="text-2xl font-bold text-purple">
                  {Object.keys(byCategory).length} / {categories.length}
                </div>
                <div className="text-xs text-text-muted mt-1">
                  Categories Used
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
