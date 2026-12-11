import { useState } from 'react'
import { CampaignModal } from './components/CampaignModal'
import { Footer } from './components/Footer'
import { Navbar } from './components/Navbar'
import { placeholderCampaigns } from './data/campaigns'
import { HomePage } from './pages/HomePage'
import './App.css'

function App() {
  const [selectedCampaignId, setSelectedCampaignId] = useState<number | null>(
    null,
  )

  const selectedCampaign =
    selectedCampaignId === null
      ? undefined
      : placeholderCampaigns.find(
          (campaign) => campaign.id === selectedCampaignId,
        )

  const scrollToSection = (sectionId?: string) => {
    if (sectionId) {
      document
        .getElementById(sectionId)
        ?.scrollIntoView({ behavior: 'smooth', block: 'start' })
      return
    }

    window.scrollTo({ top: 0, behavior: 'smooth' })
  }

  const handleViewCampaign = (campaignId: number) => {
    setSelectedCampaignId(campaignId)
  }

  const handleCloseCampaign = () => {
    setSelectedCampaignId(null)
  }

  return (
    <div className="app-shell">
      <Navbar onNavigateHome={scrollToSection} />
      <HomePage onViewCampaign={handleViewCampaign} />
      <Footer onNavigateHome={scrollToSection} />

      {selectedCampaign && (
        <CampaignModal
          campaign={selectedCampaign}
          onClose={handleCloseCampaign}
        />
      )}
    </div>
  )
}

export default App
