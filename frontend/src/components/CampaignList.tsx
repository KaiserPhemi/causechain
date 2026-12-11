import type { Campaign } from '../data/campaigns'
import { CampaignCard } from './CampaignCard'

interface CampaignListProps {
  campaigns: Campaign[]
  onViewCampaign: (campaignId: number) => void
}

export function CampaignList({
  campaigns,
  onViewCampaign,
}: CampaignListProps) {
  if (campaigns.length === 0) {
    return (
      <div className="empty-state">
        <h3>No campaigns yet</h3>
        <p>Campaigns will appear here once they are created on Base Sepolia.</p>
      </div>
    )
  }

  return (
    <div className="campaign-grid">
      {campaigns.map((campaign) => (
        <CampaignCard
          key={campaign.id}
          campaign={campaign}
          onViewCampaign={onViewCampaign}
        />
      ))}
    </div>
  )
}
