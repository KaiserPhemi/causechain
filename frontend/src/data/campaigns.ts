export type CampaignStatus = 'funding' | 'in-progress' | 'completed'

export interface Campaign {
  id: string
  title: string
  summary: string
  category: string
  recipient: string
  raisedEth: number
  goalEth: number
  milestonesApproved: number
  milestonesTotal: number
  status: CampaignStatus
}

// Placeholder campaigns used until CauseChain contract reads are wired up.
export const placeholderCampaigns: Campaign[] = [
  {
    id: 'solar-kigali',
    title: 'Solar micro-grid for Kigali',
    summary:
      'Bring reliable, community-owned solar power to 120 households and a neighbourhood clinic.',
    category: 'Climate',
    recipient: 'Amani Energy Co-op',
    raisedEth: 12.4,
    goalEth: 20,
    milestonesApproved: 2,
    milestonesTotal: 4,
    status: 'funding',
  },
  {
    id: 'water-sensors',
    title: 'Open-source clean water sensors',
    summary:
      'Deploy low-cost sensors that give three river communities real-time water-quality alerts.',
    category: 'Public good',
    recipient: 'ClearWater Labs',
    raisedEth: 8.75,
    goalEth: 10,
    milestonesApproved: 2,
    milestonesTotal: 3,
    status: 'in-progress',
  },
  {
    id: 'coding-lab-lagos',
    title: 'Community coding lab in Lagos',
    summary:
      'Equip a free neighbourhood lab with laptops, mentors and a 12-week web3 curriculum.',
    category: 'Education',
    recipient: 'Yaba Learning Collective',
    raisedEth: 18.2,
    goalEth: 18.2,
    milestonesApproved: 3,
    milestonesTotal: 3,
    status: 'completed',
  },
]
