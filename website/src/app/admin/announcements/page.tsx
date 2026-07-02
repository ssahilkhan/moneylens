"use client";

import { useState } from "react";
import { Megaphone, Send, Eye } from "lucide-react";

const initial = [
  {
    title: "New Wealth Dashboard Live!",
    content: "Track investments, live market prices, and get AI-powered wealth insights.",
    status: "published",
    date: "2025-06-01",
    views: 1240,
  },
  {
    title: "Launch Offer Extended",
    content: "Use FIRSTUSER50 for 50% off. Limited time offer for first 1000 users.",
    status: "published",
    date: "2025-05-15",
    views: 2847,
  },
];

export default function AnnouncementsPage() {
  const [announcements] = useState(initial);
  const [title, setTitle] = useState("");
  const [content, setContent] = useState("");

  return (
    <div>
      <div className="mb-6">
        <h1 className="text-2xl font-bold">Announcements</h1>
        <p className="text-sm text-text-secondary mt-1">
          Create and manage in-app announcements.
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="glass p-5">
          <h2 className="font-semibold text-sm mb-4 flex items-center gap-2">
            <Megaphone className="w-4 h-4 text-electric-blue" />
            New Announcement
          </h2>
          <div className="space-y-4">
            <div>
              <label className="text-xs text-text-muted block mb-1.5">
                Title
              </label>
              <input
                type="text"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="e.g. New Feature Release"
                className="w-full bg-card-light border border-border-subtle rounded-xl px-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors"
              />
            </div>
            <div>
              <label className="text-xs text-text-muted block mb-1.5">
                Content
              </label>
              <textarea
                value={content}
                onChange={(e) => setContent(e.target.value)}
                placeholder="Write your announcement..."
                rows={4}
                className="w-full bg-card-light border border-border-subtle rounded-xl px-4 py-2.5 text-sm text-text-primary placeholder:text-text-muted outline-none focus:border-electric-blue/50 transition-colors resize-none"
              />
            </div>
            <button className="flex items-center gap-2 px-5 py-2.5 rounded-full bg-electric-blue text-white text-sm font-medium hover:bg-electric-blue/90 transition-all">
              <Send className="w-4 h-4" />
              Publish Announcement
            </button>
          </div>
        </div>

        <div>
          <h2 className="font-semibold text-sm mb-4">Previous Announcements</h2>
          <div className="space-y-3">
            {announcements.map((a, i) => (
              <div key={i} className="glass p-4">
                <div className="flex items-start justify-between mb-2">
                  <h3 className="font-medium text-sm">{a.title}</h3>
                  <span className="text-xs px-2 py-0.5 rounded-full bg-mint-green/10 text-mint-green">
                    {a.status}
                  </span>
                </div>
                <p className="text-xs text-text-secondary mb-3">{a.content}</p>
                <div className="flex items-center justify-between text-xs text-text-muted">
                  <span>{a.date}</span>
                  <span className="flex items-center gap-1">
                    <Eye className="w-3 h-3" />
                    {a.views} views
                  </span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
