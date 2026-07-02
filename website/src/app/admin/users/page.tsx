"use client";

import { Search, Filter, MoreHorizontal } from "lucide-react";
import { useState } from "react";

const allUsers = Array.from({ length: 20 }, (_, i) => ({
  id: i + 1,
  name: [
    "Rahul Sharma",
    "Priya Patel",
    "Amit Kumar",
    "Neha Singh",
    "Vikram Reddy",
    "Ananya Gupta",
    "Suresh Nair",
    "Deepa Iyer",
    "Arun Joshi",
    "Kavita Desai",
    "Rohan Mehta",
    "Pooja Saxena",
    "Manish Agarwal",
    "Swati Kulkarni",
    "Gaurav Thakur",
    "Nandini Rajan",
    "Karan Bhatia",
    "Isha Malhotra",
    "Rajesh Pillai",
    "Tanya Kapoor",
  ][i],
  email: `user${i + 1}@example.com`,
  plan: ["Free", "Monthly", "Yearly"][i % 3],
  status: i % 5 === 0 ? "inactive" : "active",
  joined: `2025-${String((i % 12) + 1).padStart(2, "0")}-${String((i % 28) + 1).padStart(2, "0")}`,
  revenue: [0, 100, 1200][i % 3],
}));

export default function UsersPage() {
  const [search, setSearch] = useState("");

  const filtered = allUsers.filter(
    (u) =>
      u.name.toLowerCase().includes(search.toLowerCase()) ||
      u.email.toLowerCase().includes(search.toLowerCase())
  );

  return (
    <div>
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold">Users</h1>
          <p className="text-sm text-text-secondary mt-1">
            {allUsers.length} total users
          </p>
        </div>
      </div>

      <div className="flex items-center gap-3 mb-6">
        <div className="relative flex-1 max-w-sm">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-muted" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search users..."
            className="w-full bg-card-light border border-border-subtle rounded-xl pl-10 pr-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors"
          />
        </div>
        <button className="flex items-center gap-2 px-4 py-2.5 rounded-xl border border-border-subtle text-sm text-text-secondary hover:bg-card-light transition-all">
          <Filter className="w-4 h-4" />
          Filters
        </button>
      </div>

      <div className="glass overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b border-border-subtle">
                <th className="text-left px-4 py-3 font-medium text-text-muted text-xs uppercase tracking-wider">
                  User
                </th>
                <th className="text-left px-4 py-3 font-medium text-text-muted text-xs uppercase tracking-wider">
                  Plan
                </th>
                <th className="text-left px-4 py-3 font-medium text-text-muted text-xs uppercase tracking-wider">
                  Status
                </th>
                <th className="text-left px-4 py-3 font-medium text-text-muted text-xs uppercase tracking-wider">
                  Joined
                </th>
                <th className="text-left px-4 py-3 font-medium text-text-muted text-xs uppercase tracking-wider">
                  Revenue
                </th>
                <th className="w-10 px-4 py-3" />
              </tr>
            </thead>
            <tbody>
              {filtered.map((u) => (
                <tr
                  key={u.id}
                  className="border-b border-border-subtle last:border-0 hover:bg-card-light/50 transition-colors"
                >
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-3">
                      <div className="w-8 h-8 rounded-full bg-gradient-to-br from-electric-blue to-purple flex items-center justify-center text-xs font-bold text-white">
                        {u.name.split(" ").map((n) => n[0]).join("")}
                      </div>
                      <div>
                        <div className="font-medium">{u.name}</div>
                        <div className="text-xs text-text-muted">{u.email}</div>
                      </div>
                    </div>
                  </td>
                  <td className="px-4 py-3">
                    <span
                      className={`px-2 py-0.5 rounded-full text-xs font-medium ${
                        u.plan === "Yearly"
                          ? "bg-purple/10 text-purple"
                          : u.plan === "Monthly"
                          ? "bg-electric-blue/10 text-electric-blue"
                          : "bg-card-light text-text-muted"
                      }`}
                    >
                      {u.plan}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-1.5">
                      <span
                        className={`w-1.5 h-1.5 rounded-full ${
                          u.status === "active" ? "bg-mint-green" : "bg-red"
                        }`}
                      />
                      <span className="text-xs capitalize">{u.status}</span>
                    </div>
                  </td>
                  <td className="px-4 py-3 text-text-secondary text-xs">
                    {u.joined}
                  </td>
                  <td className="px-4 py-3 font-medium">
                    {u.revenue > 0 ? `₹${u.revenue}` : "-"}
                  </td>
                  <td className="px-4 py-3">
                    <button className="p-1 text-text-muted hover:text-text-primary transition-colors">
                      <MoreHorizontal className="w-4 h-4" />
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
