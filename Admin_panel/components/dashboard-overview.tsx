"use client"

import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import {
  LineChart,
  Line,
  PieChart,
  Pie,
  Cell,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  Legend,
  ResponsiveContainer,
} from "recharts"

export default function DashboardOverview() {
  // Mock data
  const stats = [
    { label: "Active Users", value: "2,847", change: "+12%", status: "positive" },
    { label: "Monthly Revenue", value: "$48,320", change: "+8%", status: "positive" },
    { label: "Pending Requests", value: "156", change: "+3%", status: "neutral" },
    { label: "System Health", value: "99.8%", change: "Excellent", status: "positive" },
  ]

  const userDistribution = [
    { name: "Mothers", value: 1200 },
    { name: "Doctors", value: 450 },
    { name: "Caretakers", value: 380 },
    { name: "Nutritionists", value: 220 },
    { name: "Vendors", value: 180 },
  ]

  const revenueData = [
    { month: "Jan", Consultations: 4000, Marketplace: 2400, Caretakers: 2400 },
    { month: "Feb", Consultations: 3000, Marketplace: 1398, Caretakers: 2210 },
    { month: "Mar", Consultations: 2000, Marketplace: 9800, Caretakers: 2290 },
    { month: "Apr", Consultations: 2780, Marketplace: 3908, Caretakers: 2000 },
    { month: "May", Consultations: 1890, Marketplace: 4800, Caretakers: 2181 },
    { month: "Jun", Consultations: 2390, Marketplace: 3800, Caretakers: 2500 },
  ]

  const colors = ["#3b82f6", "#8b5cf6", "#ec4899", "#f59e0b", "#10b981"]

  return (
    <div className="space-y-8">
      {/* Stats Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        {stats.map((stat) => (
          <Card key={stat.label} className="bg-card border-border">
            <CardHeader className="pb-3">
              <CardTitle className="text-sm font-medium text-muted-foreground">{stat.label}</CardTitle>
            </CardHeader>
            <CardContent>
              <div className="flex items-end justify-between">
                <div>
                  <p className="text-2xl font-bold text-foreground">{stat.value}</p>
                  <p className={`text-xs mt-1 ${stat.status === "positive" ? "text-green-500" : "text-amber-500"}`}>
                    {stat.change}
                  </p>
                </div>
              </div>
            </CardContent>
          </Card>
        ))}
      </div>

      {/* Charts Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Revenue Chart */}
        <Card className="lg:col-span-2 bg-card border-border">
          <CardHeader>
            <CardTitle>Revenue Trends</CardTitle>
            <CardDescription>Last 6 months by service category</CardDescription>
          </CardHeader>
          <CardContent className="h-80">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={revenueData}>
                <CartesianGrid strokeDasharray="3 3" stroke="#333" />
                <XAxis dataKey="month" stroke="#666" />
                <YAxis stroke="#666" />
                <Tooltip
                  contentStyle={{
                    backgroundColor: "#1a1a1a",
                    border: "1px solid #333",
                    borderRadius: "8px",
                  }}
                  cursor={{ stroke: "#666" }}
                />
                <Legend />
                <Line type="monotone" dataKey="Consultations" stroke="#3b82f6" strokeWidth={2} dot={false} />
                <Line type="monotone" dataKey="Marketplace" stroke="#8b5cf6" strokeWidth={2} dot={false} />
                <Line type="monotone" dataKey="Caretakers" stroke="#ec4899" strokeWidth={2} dot={false} />
              </LineChart>
            </ResponsiveContainer>
          </CardContent>
        </Card>

        {/* User Distribution */}
        <Card className="bg-card border-border">
          <CardHeader>
            <CardTitle>User Distribution</CardTitle>
            <CardDescription>Total: 2,430 active users</CardDescription>
          </CardHeader>
          <CardContent className="h-80">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie
                  data={userDistribution}
                  cx="50%"
                  cy="50%"
                  labelLine={false}
                  label={(entry) => `${entry.name}: ${entry.value}`}
                  outerRadius={80}
                  fill="#8884d8"
                  dataKey="value"
                >
                  {userDistribution.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={colors[index % colors.length]} />
                  ))}
                </Pie>
                <Tooltip
                  contentStyle={{
                    backgroundColor: "#1a1a1a",
                    border: "1px solid #333",
                    borderRadius: "8px",
                  }}
                />
              </PieChart>
            </ResponsiveContainer>
          </CardContent>
        </Card>
      </div>

      {/* Recent Activity */}
      <Card className="bg-card border-border">
        <CardHeader>
          <CardTitle>Recent Activity</CardTitle>
          <CardDescription>Latest system events and transactions</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="space-y-4">
            {[
              {
                event: "New Doctor Registration",
                user: "Dr. Fatima Ahmed",
                time: "2 hours ago",
              },
              {
                event: "Marketplace Order Placed",
                user: "Order #12847",
                time: "4 hours ago",
              },
              {
                event: "Consultation Completed",
                user: "Session #5623",
                time: "6 hours ago",
              },
              {
                event: "Caretaker Bid Accepted",
                user: "Bid #8934",
                time: "8 hours ago",
              },
            ].map((activity, i) => (
              <div key={i} className="flex items-center justify-between py-3 border-b border-border last:border-0">
                <div>
                  <p className="text-sm font-medium text-foreground">{activity.event}</p>
                  <p className="text-xs text-muted-foreground">{activity.user}</p>
                </div>
                <p className="text-xs text-muted-foreground">{activity.time}</p>
              </div>
            ))}
          </div>
        </CardContent>
      </Card>
    </div>
  )
}
