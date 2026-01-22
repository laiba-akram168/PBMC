"use client"

import { useState } from "react"
import { Download, Calendar, TrendingUp, Users, Activity, Zap, RefreshCw } from "lucide-react"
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
  Legend,
  BarChart,
  Bar,
} from "recharts"
import { useAnalytics } from "@/hooks/use-analytics"

export default function AnalyticsDashboard() {
  const [activeTab, setActiveTab] = useState("overview")
  const [dateRange, setDateRange] = useState("month")

  const {
    loading,
    kpis,
    userStats,
    userDemographics,
    serviceBreakdown,
    revenueData,
    performanceData,
    topServices,
    topProducts,
  } = useAnalytics()

  const kpiData = [
    {
      label: "Total Users",
      value: loading ? "..." : kpis.totalUsers,
      change: `+${userStats.newUsersThisMonth} this month`,
      status: "positive",
      icon: Users,
    },
    {
      label: "Active Sessions",
      value: loading ? "..." : kpis.activeSessions,
      change: "Last 7 days",
      status: "positive",
      icon: Activity,
    },
    {
      label: "Conversion Rate",
      value: loading ? "..." : kpis.conversionRate,
      change: "Paid / Total",
      status: "positive",
      icon: TrendingUp,
    },
    {
      label: "New Users",
      value: loading ? "..." : kpis.newUsersThisMonth,
      change: "This month",
      status: "positive",
      icon: Zap,
    },
  ]

  // Conversion funnel from real data
  const conversionFunnel = [
    { stage: "Total Users", count: userStats.totalUsers, percentage: 100 },
    { stage: "Active Users", count: userStats.activeUsersThisWeek, percentage: userStats.totalUsers > 0 ? Math.round((userStats.activeUsersThisWeek / userStats.totalUsers) * 100) : 0 },
    { stage: "Mothers", count: userStats.mothers, percentage: userStats.totalUsers > 0 ? Math.round((userStats.mothers / userStats.totalUsers) * 100) : 0 },
    { stage: "Service Providers", count: userStats.doctors + userStats.caretakers + userStats.nutritionists, percentage: userStats.totalUsers > 0 ? Math.round(((userStats.doctors + userStats.caretakers + userStats.nutritionists) / userStats.totalUsers) * 100) : 0 },
  ]

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold text-white">Analytics & Reporting</h1>
          <p className="text-[#BFDED0] mt-2">Real-time performance metrics and insights</p>
        </div>
        <div className="flex gap-2">
          {loading && (
            <div className="flex items-center gap-2 text-[#BFDED0]">
              <RefreshCw className="w-4 h-4 animate-spin" />
              <span className="text-sm">Updating...</span>
            </div>
          )}
          <Button variant="outline" size="sm" className="gap-2 bg-transparent border-[#567266] text-white hover:bg-[#3D5A4F]">
            <Calendar className="w-4 h-4" />
            <select
              value={dateRange}
              onChange={(e) => setDateRange(e.target.value)}
              className="bg-transparent border-0 text-sm focus:outline-none cursor-pointer text-white"
            >
              <option value="week" className="bg-[#3D5A4F] text-white">Last Week</option>
              <option value="month" className="bg-[#3D5A4F] text-white">Last Month</option>
              <option value="quarter" className="bg-[#3D5A4F] text-white">Last Quarter</option>
              <option value="year" className="bg-[#3D5A4F] text-white">Last Year</option>
            </select>
          </Button>
          <Button variant="outline" size="sm" className="gap-2 bg-transparent border-[#567266] text-white hover:bg-[#3D5A4F]">
            <Download className="w-4 h-4" />
            Export Report
          </Button>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        {kpiData.map((kpi) => {
          const Icon = kpi.icon
          return (
            <Card key={kpi.label} className="bg-[#3D5A4F] border-[#567266]">
              <CardContent className="pt-6">
                <div className="flex items-center justify-between mb-4">
                  <p className="text-sm text-[#BFDED0]">{kpi.label}</p>
                  <Icon className="w-5 h-5 text-[#7CB8A5]" />
                </div>
                <p className="text-2xl font-bold text-white">{kpi.value}</p>
                <p className={`text-xs mt-2 ${kpi.status === "positive" ? "text-[#7CB8A5]" : "text-red-400"}`}>
                  {kpi.change}
                </p>
              </CardContent>
            </Card>
          )
        })}
      </div>

      {/* Main Analytics Tabs */}
      <Card className="bg-[#3D5A4F] border-[#567266]">
        <Tabs defaultValue="overview" value={activeTab} onValueChange={setActiveTab}>
          <TabsList className="w-full justify-start border-b border-[#567266] bg-transparent p-0 rounded-none">
            <TabsTrigger
              value="overview"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              Overview
            </TabsTrigger>
            <TabsTrigger
              value="services"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              Services
            </TabsTrigger>
            <TabsTrigger
              value="products"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              Products
            </TabsTrigger>
            <TabsTrigger
              value="users"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              User Analytics
            </TabsTrigger>
            <TabsTrigger
              value="revenue"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              Revenue
            </TabsTrigger>
          </TabsList>

          {/* Overview Tab */}
          <TabsContent value="overview" className="space-y-6 p-6">
            {/* Performance Chart */}
            <div>
              <h3 className="text-lg font-semibold text-white mb-4">Performance Metrics (Last 5 Weeks)</h3>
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
                    <XAxis dataKey="week" stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                    <YAxis stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                    <Tooltip
                      contentStyle={{
                        backgroundColor: "#2C4A3E",
                        border: "1px solid #567266",
                        borderRadius: "8px",
                        color: "#FFFFFF",
                      }}
                      labelStyle={{ color: "#FFFFFF" }}
                      itemStyle={{ color: "#FFFFFF" }}
                    />
                    <Legend wrapperStyle={{ color: "#BFDED0" }} />
                    <Area type="monotone" dataKey="users" name="New Users" stroke="#7CB8A5" fillOpacity={1} fill="url(#colorUsers)" />
                    <Area type="monotone" dataKey="revenue" name="Revenue (PKR)" stroke="#9DD4BE" fillOpacity={1} fill="url(#colorRevenue)" />
                  </AreaChart>
                </ResponsiveContainer>
              </div>
            </div>

            {/* Service & Conversion Breakdown */}
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <div>
                <h3 className="text-lg font-semibold text-white mb-4">Service Breakdown</h3>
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
                          backgroundColor: "#2C4A3E",
                          border: "1px solid #567266",
                          borderRadius: "8px",
                          color: "#FFFFFF",
                        }}
                        itemStyle={{ color: "#FFFFFF" }}
                      />
                      <Legend wrapperStyle={{ color: "#BFDED0" }} />
                    </PieChart>
                  </ResponsiveContainer>
                </div>
              </div>

              {/* Conversion Funnel */}
              <div>
                <h3 className="text-lg font-semibold text-white mb-4">User Distribution</h3>
                <div className="space-y-3">
                  {conversionFunnel.map((stage, index) => (
                    <div key={index}>
                      <div className="flex items-center justify-between mb-1">
                        <span className="text-sm text-white">{stage.stage}</span>
                        <span className="text-sm font-semibold text-white">{stage.count.toLocaleString()}</span>
                      </div>
                      <div className="w-full bg-[#2C4A3E] rounded-full h-2 overflow-hidden">
                        <div
                          className="bg-gradient-to-r from-[#7CB8A5] to-[#9DD4BE] h-full rounded-full transition-all duration-500"
                          style={{ width: `${stage.percentage}%` }}
                        />
                      </div>
                      <span className="text-xs text-[#BFDED0]">{stage.percentage}%</span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </TabsContent>

          {/* Services Tab */}
          <TabsContent value="services" className="p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Top Services (Real-time)</h3>
            {loading ? (
              <div className="flex items-center justify-center py-12">
                <RefreshCw className="w-6 h-6 animate-spin text-[#7CB8A5]" />
                <span className="ml-2 text-[#BFDED0]">Loading services...</span>
              </div>
            ) : topServices.length === 0 ? (
              <div className="text-center py-12 text-[#BFDED0]">
                No service data available yet
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="border-b border-[#567266] bg-[#2C4A3E]">
                      <th className="px-6 py-3 text-left text-sm font-semibold text-white">Service Name</th>
                      <th className="px-6 py-3 text-left text-sm font-semibold text-white">Bookings</th>
                      <th className="px-6 py-3 text-left text-sm font-semibold text-white">Rating</th>
                      <th className="px-6 py-3 text-left text-sm font-semibold text-white">Revenue</th>
                    </tr>
                  </thead>
                  <tbody>
                    {topServices.map((service, index) => (
                      <tr key={index} className="border-b border-[#567266] hover:bg-[#2C4A3E] transition-colors">
                        <td className="px-6 py-3 text-sm text-white">{service.name}</td>
                        <td className="px-6 py-3 text-sm font-medium text-white">{service.bookings}</td>
                        <td className="px-6 py-3 text-sm text-[#7CB8A5]">★ {service.rating}</td>
                        <td className="px-6 py-3 text-sm font-semibold text-white">{service.revenue}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </TabsContent>

          {/* Products Tab */}
          <TabsContent value="products" className="p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Top Products (Real-time)</h3>
            {loading ? (
              <div className="flex items-center justify-center py-12">
                <RefreshCw className="w-6 h-6 animate-spin text-[#7CB8A5]" />
                <span className="ml-2 text-[#BFDED0]">Loading products...</span>
              </div>
            ) : topProducts.length === 0 ? (
              <div className="text-center py-12 text-[#BFDED0]">
                No product data available yet
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="border-b border-[#567266] bg-[#2C4A3E]">
                      <th className="px-6 py-3 text-left text-sm font-semibold text-white">Product Name</th>
                      <th className="px-6 py-3 text-left text-sm font-semibold text-white">Total Sales</th>
                      <th className="px-6 py-3 text-left text-sm font-semibold text-white">Revenue</th>
                    </tr>
                  </thead>
                  <tbody>
                    {topProducts.map((product, index) => (
                      <tr key={index} className="border-b border-[#567266] hover:bg-[#2C4A3E] transition-colors">
                        <td className="px-6 py-3 text-sm text-white">{product.name}</td>
                        <td className="px-6 py-3 text-sm font-medium text-white">{product.sales}</td>
                        <td className="px-6 py-3 text-sm font-semibold text-white">{product.revenue}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </TabsContent>

          {/* User Analytics Tab */}
          <TabsContent value="users" className="p-6">
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              {/* User Demographics */}
              <div>
                <h3 className="text-lg font-semibold text-white mb-4">User Demographics (Real-time)</h3>
                <div className="space-y-3">
                  {userDemographics.map((demo) => (
                    <div key={demo.segment}>
                      <div className="flex items-center justify-between mb-1">
                        <span className="text-sm text-white">{demo.segment}</span>
                        <span className="text-sm font-semibold text-white">{demo.count.toLocaleString()}</span>
                      </div>
                      <div className="w-full bg-[#2C4A3E] rounded-full h-2 overflow-hidden">
                        <div
                          className="bg-gradient-to-r from-[#7CB8A5] to-[#9DD4BE] h-full rounded-full transition-all duration-500"
                          style={{ width: `${demo.percentage}%` }}
                        />
                      </div>
                      <span className="text-xs text-[#BFDED0]">{demo.percentage}% of total</span>
                    </div>
                  ))}
                </div>
              </div>

              {/* User Growth */}
              <div>
                <h3 className="text-lg font-semibold text-white mb-4">Weekly User Activity</h3>
                <div className="h-64">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart data={performanceData}>
                      <CartesianGrid strokeDasharray="3 3" stroke="#567266" />
                      <XAxis dataKey="week" stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                      <YAxis stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                      <Tooltip
                        contentStyle={{
                          backgroundColor: "#2C4A3E",
                          border: "1px solid #567266",
                          borderRadius: "8px",
                          color: "#FFFFFF",
                        }}
                        labelStyle={{ color: "#FFFFFF" }}
                        itemStyle={{ color: "#FFFFFF" }}
                      />
                      <Bar dataKey="users" name="New Users" fill="#7CB8A5" radius={[4, 4, 0, 0]} />
                      <Bar dataKey="consultations" name="Consultations" fill="#9DD4BE" radius={[4, 4, 0, 0]} />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              </div>
            </div>

            {/* User Stats Cards */}
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mt-6">
              <Card className="bg-[#2C4A3E] border-[#567266]">
                <CardContent className="pt-4 pb-4">
                  <p className="text-xs text-[#BFDED0]">Mothers</p>
                  <p className="text-xl font-bold text-white">{userStats.mothers.toLocaleString()}</p>
                </CardContent>
              </Card>
              <Card className="bg-[#2C4A3E] border-[#567266]">
                <CardContent className="pt-4 pb-4">
                  <p className="text-xs text-[#BFDED0]">Doctors</p>
                  <p className="text-xl font-bold text-white">{userStats.doctors.toLocaleString()}</p>
                </CardContent>
              </Card>
              <Card className="bg-[#2C4A3E] border-[#567266]">
                <CardContent className="pt-4 pb-4">
                  <p className="text-xs text-[#BFDED0]">Caretakers</p>
                  <p className="text-xl font-bold text-white">{userStats.caretakers.toLocaleString()}</p>
                </CardContent>
              </Card>
              <Card className="bg-[#2C4A3E] border-[#567266]">
                <CardContent className="pt-4 pb-4">
                  <p className="text-xs text-[#BFDED0]">Vendors</p>
                  <p className="text-xl font-bold text-white">{userStats.vendors.toLocaleString()}</p>
                </CardContent>
              </Card>
            </div>
          </TabsContent>

          {/* Revenue Tab */}
          <TabsContent value="revenue" className="p-6">
            <h3 className="text-lg font-semibold text-white mb-4">Monthly Revenue Breakdown (Real-time)</h3>
            <div className="h-80 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={revenueData}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#567266" />
                  <XAxis dataKey="month" stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                  <YAxis stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: "#2C4A3E",
                      border: "1px solid #567266",
                      borderRadius: "8px",
                      color: "#FFFFFF",
                    }}
                    labelStyle={{ color: "#FFFFFF" }}
                    itemStyle={{ color: "#FFFFFF" }}
                    formatter={(value: number) => [`PKR ${value.toLocaleString()}`, '']}
                  />
                  <Legend wrapperStyle={{ color: "#BFDED0" }} />
                  <Bar dataKey="consultations" name="Consultations" stackId="a" fill="#7CB8A5" />
                  <Bar dataKey="marketplace" name="Marketplace" stackId="a" fill="#9DD4BE" />
                  <Bar dataKey="caretakers" name="Caretakers" stackId="a" fill="#A8D5C3" />
                  <Bar dataKey="nutrition" name="Nutrition" stackId="a" fill="#6FA889" />
                </BarChart>
              </ResponsiveContainer>
            </div>

            {/* Revenue Summary Cards */}
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mt-6">
              {revenueData.length > 0 && (
                <>
                  <Card className="bg-[#2C4A3E] border-[#567266]">
                    <CardContent className="pt-4 pb-4">
                      <p className="text-xs text-[#BFDED0]">Total Consultations</p>
                      <p className="text-xl font-bold text-white">
                        PKR {revenueData.reduce((sum, d) => sum + d.consultations, 0).toLocaleString()}
                      </p>
                    </CardContent>
                  </Card>
                  <Card className="bg-[#2C4A3E] border-[#567266]">
                    <CardContent className="pt-4 pb-4">
                      <p className="text-xs text-[#BFDED0]">Total Marketplace</p>
                      <p className="text-xl font-bold text-white">
                        PKR {revenueData.reduce((sum, d) => sum + d.marketplace, 0).toLocaleString()}
                      </p>
                    </CardContent>
                  </Card>
                  <Card className="bg-[#2C4A3E] border-[#567266]">
                    <CardContent className="pt-4 pb-4">
                      <p className="text-xs text-[#BFDED0]">Total Caretakers</p>
                      <p className="text-xl font-bold text-white">
                        PKR {revenueData.reduce((sum, d) => sum + d.caretakers, 0).toLocaleString()}
                      </p>
                    </CardContent>
                  </Card>
                  <Card className="bg-[#2C4A3E] border-[#567266]">
                    <CardContent className="pt-4 pb-4">
                      <p className="text-xs text-[#BFDED0]">Grand Total</p>
                      <p className="text-xl font-bold text-[#7CB8A5]">
                        PKR {revenueData.reduce((sum, d) => sum + d.total, 0).toLocaleString()}
                      </p>
                    </CardContent>
                  </Card>
                </>
              )}
            </div>
          </TabsContent>
        </Tabs>
      </Card>
    </div>
  )
}
