import DashboardLayout from '@/components/dashboard-layout'
import CaretakerVerificationTable from '@/components/caretaker-verification-table'

export default function CaretakerVerificationPage() {
  return (
    <DashboardLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            Caretaker Verification
          </h1>
          <p className="text-muted-foreground">
            Review and approve caretaker registration applications
          </p>
        </div>
        <CaretakerVerificationTable />
      </div>
    </DashboardLayout>
  )
}
