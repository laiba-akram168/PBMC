"use client"

import type React from "react"

import { useState } from "react"
import Link from "next/link"
import { Menu, X } from "lucide-react"
import { Button } from "@/components/ui/button"

export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const [sidebarOpen, setSidebarOpen] = useState(true)

  const navigationItems = [
    { label: "Dashboard", href: "/", icon: "📊" },
    { label: "Users & Roles", href: "/users", icon: "👥" },
    { label: "Doctors", href: "/doctors", icon: "👨‍⚕️" },
    { label: "Caretaker Verification", href: "/caretaker-verification", icon: "👩‍🍼" },
    { label: "Services", href: "/services", icon: "🏥" },
    { label: "Marketplace", href: "/marketplace", icon: "🛍️" },
    { label: "Financial", href: "/financial", icon: "💰" },
    { label: "Analytics", href: "/analytics", icon: "📈" },
    { label: "Settings", href: "/settings", icon: "⚙️" },
  ]

  return (
    <div className="flex h-screen bg-background">
      {/* Sidebar */}
      <aside
        className={`${
          sidebarOpen ? "w-64" : "w-20"
        } bg-card border-r border-border transition-all duration-300 flex flex-col`}
      >
        {/* Logo */}
        <div className="p-6 border-b border-border">
          <h1 className="text-xl font-bold text-foreground">PBMC</h1>
          <p className="text-xs text-muted-foreground mt-1">Admin Panel</p>
        </div>

        {/* Navigation */}
        <nav className="flex-1 overflow-y-auto p-4 space-y-2">
          {navigationItems.map((item) => (
            <Link
              key={item.href}
              href={item.href}
              className="flex items-center gap-3 px-4 py-3 rounded-lg hover:bg-accent transition-colors text-sm text-foreground hover:text-accent-foreground"
            >
              <span className="text-lg">{item.icon}</span>
              {sidebarOpen && <span>{item.label}</span>}
            </Link>
          ))}
        </nav>

        {/* Toggle Button */}
        <div className="p-4 border-t border-border">
          <Button variant="ghost" size="sm" onClick={() => setSidebarOpen(!sidebarOpen)} className="w-full">
            {sidebarOpen ? <X className="w-4 h-4" /> : <Menu className="w-4 h-4" />}
          </Button>
        </div>
      </aside>

      {/* Main Content */}
      <main className="flex-1 overflow-auto bg-background">
        {/* Header */}
        <header className="border-b border-border bg-card sticky top-0 z-10">
          <div className="px-8 py-6 flex items-center justify-between">
            <div>
              <h2 className="text-2xl font-bold text-foreground">Post Birth Mother Care</h2>
              <p className="text-sm text-muted-foreground">Central Administration Hub</p>
            </div>
            <div className="flex items-center gap-4">
              <Button variant="outline" size="sm">
                Help & Support
              </Button>
              <div className="w-10 h-10 rounded-full bg-accent text-accent-foreground flex items-center justify-center font-bold">
                A
              </div>
            </div>
          </div>
        </header>

        {/* Content */}
        <div className="p-8">{children}</div>
      </main>
    </div>
  )
}
