"use client"

import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import ConsultationsTable from "./consultations-table"
import DoctorsTable from "./doctors-table"

export default function ServiceTabs() {
  return (
    <Tabs defaultValue="consultations" className="w-full">
      <TabsList className="grid w-full grid-cols-2">
        <TabsTrigger value="consultations">Consultations</TabsTrigger>
        <TabsTrigger value="doctors">Doctors</TabsTrigger>
      </TabsList>
      <TabsContent value="consultations" className="mt-4">
        <ConsultationsTable />
      </TabsContent>
      <TabsContent value="doctors" className="mt-4">
        <DoctorsTable />
      </TabsContent>
    </Tabs>
  )
}