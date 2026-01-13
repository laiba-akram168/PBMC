"use client"

import { useState } from "react"
import { Download, Calendar, TrendingUp, Users, Activity, Zap } from "lucide-react"
import { Button } from "@/components/ui/button"
import { Card, CardContent } from "@/components/ui/card"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import {
  LineChart,
  Line,
  PieChart,
  Pie,
  Cell,
  AreaChart,
  Area,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
} from "recharts"

export default function AnalyticsDashboard() {
  const [activeTab, setActiveTab] = useState("overview")
  const [dateRange, setDateRange] = useState("month")

  // Performance data
  const performanceData = [
    { week: "Week 1", users: 2400, consultations: 1240, orders: 800, revenue: 3200 },
    { week: "Week 2", users: 2210, consultations: 1210, orders: 920, revenue: 3800 },
    { week: "Week 3", users: 2290, consultations: 1590, orders: 1150, revenue: 4200 },
    { week: "Week 4", users: 2000, consultations: 1880, orders: 1390, revenue: 4800 },
    { week: "Week 5", users: 2181, consultations: 1500, orders: 1050, revenue: 3900 },
  ]

  const serviceBreakdown = [
    { name: "Consultations", value: 2840, color: "#7CB8A5" },
    { name: "Marketplace", value: 1250, color: "#9DD4BE" },
    { name: "Caretaker Services", value: 1890, color: "#A8D5C3" },
    { name: "Nutrition", value: 820, color: "#6FA889" },
  ]

  const userDemographics = [
    { segment: "Mothers", count: 1200, percentage: 42 },
    { segment: "Doctors", count: 450, percentage: 16 },
    { segment: "Caretakers", count: 380, percentage: 13 },
    { segment: "Nutritionists", count: 220, percentage: 8 },
    { segment: "Vendors", count: 180, percentage: 6 },
    { segment: "Admin", count: 95, percentage: 3 },
  ]

  const conversionFunnel = [
    { stage: "Visitors", count: 12500, percentage: 100 },
    { stage: "Registered", count: 3500, percentage: 28 },
    { stage: "Active Users", count: 2525, percentage: 20 },
    { stage: "Paid Users", count: 1010, percentage: 8 },
  ]

  const topServices = [
    { name: "Post-Natal Checkup", bookings: 245, rating: 4.8, revenue: "$12,250" },
    { name: "Breastfeeding Support", bookings: 189, rating: 4.9, revenue: "$7,560" },
    { name: "Nutrition Consultation", bookings: 156, rating: 4.7, revenue: "$9,360" },
    { name: "Mental Health Support", bookings: 142, rating: 4.6, revenue: "$10,650" },
    { name: "Home Care Services", bookings: 128, rating: 4.8, revenue: "$6,400" },
  ]

  const topProducts = [
    { name: "Organic Lactation Cookies", sales: 612, revenue: "$11,627.88" },
    { name: "Prenatal Vitamins Pack", sales: 428, revenue: "$10,679.72" },
    { name: "Nursing Pillow", sales: 287, revenue: "$10,051.13" },
    { name: "Baby Care Bundle", sales: 156, revenue: "$9,358.44" },
    { name: "Postpartum Recovery Kit", sales: 92, revenue: "$8,279.08" },
  ]

  const kpis = [
    {
      label: "Total Users",
      value: "2,830",
      change: "+12.5%",
      status: "positive",
      icon: Users,
    },
    {
      label: "Active Sessions",
      value: "1,245",
      change: "+8.3%",
      status: "positive",
      icon: Activity,
    },
    {
      label: "Conversion Rate",
      value: "8.2%",
      change: "+2.1%",
      status: "positive",
      icon: TrendingUp,
    },
    {
      label: "Avg. Session Duration",
      value: "12m 34s",
      change: "-1.2%",
      status: "negative",
      icon: Zap,
    },
  ]

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold text-foreground">Analytics & Reporting</h1>
          <p className="text-muted-foreground mt-2">Performance metrics and insights</p>
        </div>
        <div className="flex gap-2">
          <Button variant="outline" size="sm" className="gap-2 bg-transparent">
            <Calendar className="w-4 h-4" />
            <select
              value={dateRange}
              onChange={(e) => setDateRange(e.target.value)}
              className="bg-transparent border-0 text-sm focus:outline-none cursor-pointer"
            >
              <option value="week">Last Week</option>
              <option value="month">Last Month</option>
              <option value="quarter">Last Quarter</option>
              <option value="year">Last Year</option>
            </select>
          </Button>
          <Button variant="outline" size="sm" className="gap-2 bg-transparent">
            <Download className="w-4 h-4" />
            Export Report
          </Button>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        {kpis.map((kpi) => {
          const Icon = kpi.icon
          return (
            <Card key={kpi.label} className="bg-card border-border">
              <CardContent className="pt-6">
                <div className="flex items-center justify-between mb-4">
                  <p className="text-sm text-muted-foreground">{kpi.label}</p>
                  <Icon className="w-5 h-5 text-accent" />
                </div>
                <p className="text-2xl font-bold text-foreground">{kpi.value}</p>
                <p className={`text-xs mt-2 ${kpi.status === "positive" ? "text-primary" : "text-destructive"}`}>
                  {kpi.change}
                </p>
              </CardContent>
            </Card>
          )
        })}
      </div>

      {/* Main Analytics Tabs */}
      <Card className="bg-card border-border">
        <Tabs defaultValue="overview" value={activeTab} onValueChange={setActiveTab}>
          <TabsList className="w-full justify-start border-b border-border bg-transparent p-0 rounded-none">
            <TabsTrigger
              value="overview"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Overview
            </TabsTrigger>
            <TabsTrigger
              value="services"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Services
            </TabsTrigger>
            <TabsTrigger
              value="products"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Products
            </TabsTrigger>
            <TabsTrigger
              value="users"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              User Analytics
            </TabsTrigger>
          </TabsList>

          {/* Overview Tab */}
          <TabsContent value="overview" className="space-y-6 p-6">
            {/* Performance Chart */}
            <div>
              <h3 className="text-lg font-semibold text-foreground mb-4">Performance Metrics</h3>
              <div className="h-80 w-full">
                <ResponsiveContainer width="100%" height="100%">
                  <AreaChart data={performanceData}>
                    <defs>
                      <linearGradient id="colorUsers" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor="#7CB8A5" stopOpacity={0.3} />
                        <stop offset="95%" stopColor="#7CB8A5" stopOpacity={0} />
                      </linearGradient>
                      <linearGradient id="colorRevenue" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor="#9DD4BE" stopOpacity={0.3} />
                        <stop offset="95%" stopColor="#9DD4BE" stopOpacity={0} />
                      </linearGradient>
                    </defs>
                    <CartesianGrid strokeDasharray="3 3" stroke="#567266" />
                    <XAxis dataKey="week" stroke="#BFDED0" />
                    <YAxis stroke="#BFDED0" />
                    <Tooltip
                      contentStyle={{
                        backgroundColor: "#3D5A4F",
                        border: "1px solid #567266",
                        borderRadius: "8px",
                      }}
                    />
                    <Area type="monotone" dataKey="users" stroke="#7CB8A5" fillOpacity={1} fill="url(#colorUsers)" />
                    <Area
                      type="monotone"
                      dataKey="revenue"
                      stroke="#9DD4BE"
                      fillOpacity={1}
                      fill="url(#colorRevenue)"
                    />
                  </AreaChart>
                </ResponsiveContainer>
              </div>
            </div>

            {/* Service & Revenue Breakdown */}
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <div>
                <h3 className="text-lg font-semibold text-foreground mb-4">Service Breakdown</h3>
                <div className="h-72">
                  <ResponsiveContainer width="100%" height="100%">
                    <PieChart>
                      <Pie
                        data={serviceBreakdown}
                        cx="50%"
                        cy="50%"
                        labelLine={false}
                        label={(entry) => `${entry.name}: ${entry.value}`}
                        outerRadius={80}
                        fill="#8884d8"
                        dataKey="value"
                      >
                        {serviceBreakdown.map((entry, index) => (
                          <Cell key={`cell-${index}`} fill={entry.color} />
                        ))}
                      </Pie>
                      <Tooltip
                        contentStyle={{
                          backgroundColor: "#3D5A4F",
                          border: "1px solid #567266",
                          borderRadius: "8px",
                        }}
                      />
                    </PieChart>
                  </ResponsiveContainer>
                </div>
              </div>

              {/* Conversion Funnel */}
              <div>
                <h3 className="text-lg font-semibold text-foreground mb-4">Conversion Funnel</h3>
                <div className="space-y-3">
                  {conversionFunnel.map((stage, index) => (
                    <div key={index}>
                      <div className="flex items-center justify-between mb-1">
                        <span className="text-sm text-foreground">{stage.stage}</span>
                        <span className="text-sm font-semibold" style={{ color: '#FFFFFF !important' }}>{stage.count.toLocaleString()}</span>
                      </div>
                      <div className="w-full bg-muted rounded-full h-2 overflow-hidden">
                        <div
                          className="bg-gradient-to-r from-primary to-secondary h-full rounded-full"
                          style={{ width: `${stage.percentage}%` }}
                        />
                      </div>
                      <span className="text-xs text-muted-foreground">{stage.percentage}%</span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </TabsContent>

          {/* Services Tab */}
          <TabsContent value="services" className="p-6">
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-border bg-muted/50">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Service Name</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Bookings</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Rating</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Revenue</th>
                  </tr>
                </thead>
                <tbody>
                  {topServices.map((service, index) => (
                    <tr key={index} className="border-b border-border hover:bg-muted/50 transition-colors">
                      <td className="px-6 py-3 text-sm text-foreground">{service.name}</td>
                      <td className="px-6 py-3 text-sm font-medium" style={{ color: '#FFFFFF !important' }}>{service.bookings}</td>
                      <td className="px-6 py-3 text-sm" style={{ color: '#FFFFFF !important' }}>★ {service.rating}</td>
                      <td className="px-6 py-3 text-sm font-semibold" style={{ color: '#FFFFFF !important' }}>{service.revenue}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </TabsContent>

          {/* Products Tab */}
          <TabsContent value="products" className="p-6">
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-border bg-muted/50">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Product Name</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Total Sales</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Revenue</th>
                  </tr>
                </thead>
                <tbody>
                  {topProducts.map((product, index) => (
                    <tr key={index} className="border-b border-border hover:bg-muted/50 transition-colors">
                      <td className="px-6 py-3 text-sm text-foreground">{product.name}</td>
                      <td className="px-6 py-3 text-sm font-medium" style={{ color: '#FFFFFF !important' }}>{product.sales}</td>
                      <td className="px-6 py-3 text-sm font-semibold" style={{ color: '#FFFFFF !important' }}>{product.revenue}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </TabsContent>

          {/* User Analytics Tab */}
          <TabsContent value="users" className="p-6">
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              {/* User Demographics */}
              <div>
                <h3 className="text-lg font-semibold text-foreground mb-4">User Demographics</h3>
                <div className="space-y-3">
                  {userDemographics.map((demo) => (
                    <div key={demo.segment}>
                      <div className="flex items-center justify-between mb-1">
                        <span className="text-sm text-foreground">{demo.segment}</span>
                        <span className="text-sm font-semibold" style={{ color: '#FFFFFF !important' }}>{demo.count.toLocaleString()}</span>
                      </div>
                      <div className="w-full bg-muted rounded-full h-2 overflow-hidden">
                        <div
                          className="bg-gradient-to-r from-primary to-accent h-full rounded-full"
                          style={{ width: `${demo.percentage}%` }}
                        />
                      </div>
                      <span className="text-xs text-muted-foreground">{demo.percentage}% of total</span>
                    </div>
                  ))}
                </div>
              </div>

              {/* User Growth */}
              <div>
                <h3 className="text-lg font-semibold text-foreground mb-4">User Growth Trend</h3>
                <div className="h-64">
                  <ResponsiveContainer width="100%" height="100%">
                    <LineChart data={performanceData}>
                      <CartesianGrid strokeDasharray="3 3" stroke="#567266" />
                      <XAxis dataKey="week" stroke="#BFDED0" />
                      <YAxis stroke="#BFDED0" />
                      <Tooltip
                        contentStyle={{
                          backgroundColor: "#3D5A4F",
                          border: "1px solid #567266",
                          borderRadius: "8px",
                        }}
                      />
                      <Line
                        type="monotone"
                        dataKey="users"
                        stroke="#7CB8A5"
                        strokeWidth={2}
                        dot={{ fill: "#7CB8A5" }}
                      />
                    </LineChart>
                  </ResponsiveContainer>
                </div>
              </div>
            </div>
          </TabsContent>
        </Tabs>
      </Card>
    </div>
  )
}
