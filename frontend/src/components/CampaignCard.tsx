import type { Campaign, CampaignStatus } from '../data/campaigns'
import { formatEth } from '../lib/format'

const statusLabels: Record<CampaignStatus, string> = {
  funding: 'Funding',
  'in-progress': 'In progress',
  completed: 'Completed',
}

interface CampaignCardProps {
  campaign: Campaign
}

export function CampaignCard({ campaign }: CampaignCardProps) {
  const progress =
    campaign.goalEth > 0
      ? Math.min(100, Math.round((campaign.raisedEth / campaign.goalEth) * 100))
      : 0
  const isComplete = campaign.status === 'completed'

  return (
    <article className="campaign-card">
      <div className="card-top">
        <span className="card-category">{campaign.category}</span>
        <span className={`status status-${campaign.status}`}>
          {statusLabels[campaign.status]}
        </span>
      </div>

      <h3>{campaign.title}</h3>
      <p className="card-summary">{campaign.summary}</p>

      <div className="card-progress">
        <div className="progress-labels">
          <strong>{formatEth(campaign.raisedEth)} ETH raised</strong>
          <span>of {formatEth(campaign.goalEth)} ETH</span>
        </div>
        <div
          className="progress-track"
          role="progressbar"
          aria-label={`${campaign.title} funding progress`}
          aria-valuemin={0}
          aria-valuemax={100}
          aria-valuenow={progress}
        >
          <span
            className={`progress-fill${isComplete ? ' progress-fill-complete' : ''}`}
            style={{ width: `${progress}%` }}
          />
        </div>
      </div>

      <div className="card-meta">
        <span>
          <strong>
            {campaign.milestonesApproved}/{campaign.milestonesTotal}
          </strong>{' '}
          milestones approved
        </span>
        <span>by {campaign.recipient}</span>
      </div>

      <button type="button" className="card-action">
        View campaign <span aria-hidden="true">&rarr;</span>
      </button>
    </article>
  )
}
