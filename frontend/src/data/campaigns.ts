export type CampaignStatus = 'funding' | 'in-progress' | 'completed'

export const campaignStatusLabels: Record<CampaignStatus, string> = {
  funding: 'Funding',
  'in-progress': 'In progress',
  completed: 'Completed',
}

export interface Campaign {
  id: number
  title: string
  summary: string
  category: string
  creator: string
  verifier: string
  recipient: string
  targetEth: number
  raisedEth: number
  releasedEth: number
  milestonesApproved: number
  milestonesTotal: number
  status: CampaignStatus
}

// Placeholder campaigns used until CauseChain contract reads are wired up.
export const placeholderCampaigns: Campaign[] = [
  {
    id: 1,
    title: 'Solar micro-grid for Kigali',
    summary:
      'Bring reliable, community-owned solar power to 120 households and a neighbourhood clinic.',
    category: 'Climate',
    creator: 'Maya Okafor',
    verifier: 'Base Impact Guild',
    recipient: 'Amani Energy Co-op',
    targetEth: 20,
    raisedEth: 12.4,
    releasedEth: 0,
    milestonesApproved: 2,
    milestonesTotal: 4,
    status: 'funding',
  },
  {
    id: 2,
    title: 'Open-source clean water sensors',
    summary:
      'Deploy low-cost sensors that give three river communities real-time water-quality alerts.',
    category: 'Public good',
    creator: 'Noah Mensah',
    verifier: 'Riverwatch Foundation',
    recipient: 'ClearWater Labs',
    targetEth: 10,
    raisedEth: 8.75,
    releasedEth: 5,
    milestonesApproved: 2,
    milestonesTotal: 3,
    status: 'in-progress',
  },
  {
    id: 3,
    title: 'Community coding lab in Lagos',
    summary:
      'Equip a free neighbourhood lab with laptops, mentors and a 12-week web3 curriculum.',
    category: 'Education',
    creator: 'Tolu Adebayo',
    verifier: 'Open Education DAO',
    recipient: 'Yaba Learning Collective',
    targetEth: 18.2,
    raisedEth: 18.2,
    releasedEth: 18.2,
    milestonesApproved: 3,
    milestonesTotal: 3,
    status: 'completed',
  },
]
