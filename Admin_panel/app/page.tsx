import DashboardLayout from "@/components/dashboard-layout"
import DashboardOverview from "@/components/dashboard-overview"
import ServiceManagement from "@/components/service-management"

export default function Page() {
  return (
    <DashboardLayout>
      <div className="space-y-8">
        <DashboardOverview />
        <div className="border-t pt-8">
          <ServiceManagement />
        </div>
      </div>
    </DashboardLayout>
  )
}
