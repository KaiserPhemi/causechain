import { useEffect, useRef } from 'react'
import { campaignStatusLabels } from '../data/campaigns'
import type { Campaign } from '../data/campaigns'
import { formatEth } from '../lib/format'

interface CampaignModalProps {
  campaign: Campaign
  onClose: () => void
}

export function CampaignModal({ campaign, onClose }: CampaignModalProps) {
  const closeButtonRef = useRef<HTMLButtonElement>(null)
  const modalRef = useRef<HTMLDivElement>(null)

  const progress =
    campaign.targetEth > 0
      ? Math.min(
          100,
          Math.round((campaign.raisedEth / campaign.targetEth) * 100),
        )
      : 0
  const milestoneProgress =
    campaign.milestonesTotal > 0
      ? Math.min(
          100,
          Math.round(
            (campaign.milestonesApproved / campaign.milestonesTotal) * 100,
          ),
        )
      : 0
  const remaining = Math.max(campaign.targetEth - campaign.raisedEth, 0)
  const isComplete = campaign.status === 'completed'
  const milestonesRemaining =
    campaign.milestonesTotal - campaign.milestonesApproved

  useEffect(() => {
    const previousOverflow = document.body.style.overflow
    const previouslyFocused = document.activeElement

    document.body.style.overflow = 'hidden'
    closeButtonRef.current?.focus()

    return () => {
      document.body.style.overflow = previousOverflow
      if (previouslyFocused instanceof HTMLElement) {
        previouslyFocused.focus()
      }
    }
  }, [])

  useEffect(() => {
    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        onClose()
        return
      }

      if (event.key !== 'Tab') return

      const modal = modalRef.current
      if (!modal) return

      const focusable = Array.from(
        modal.querySelectorAll<HTMLElement>(
          'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])',
        ),
      ).filter((element) => !element.hasAttribute('disabled'))

      if (focusable.length === 0) return

      const first = focusable[0]
      const last = focusable[focusable.length - 1]

      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault()
        last.focus()
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault()
        first.focus()
      }
    }

    document.addEventListener('keydown', handleKeyDown)
    return () => document.removeEventListener('keydown', handleKeyDown)
  }, [onClose])

  return (
    <div
      className="modal-backdrop"
      onClick={(event) => {
        if (event.target === event.currentTarget) onClose()
      }}
    >
      <div
        className="campaign-modal"
        role="dialog"
        aria-modal="true"
        aria-labelledby="campaign-modal-title"
        ref={modalRef}
      >
        <div className="modal-topbar">
          <span className="modal-eyebrow">Campaign details</span>
          <button
            type="button"
            className="modal-close"
            aria-label="Close campaign details"
            onClick={onClose}
            ref={closeButtonRef}
          >
            <span aria-hidden="true">&times;</span>
          </button>
        </div>

        <div className="modal-content">
          <header className="campaign-header">
            <div className="campaign-header-meta">
              <span className="card-category">{campaign.category}</span>
              <span className={`status status-${campaign.status}`}>
                {campaignStatusLabels[campaign.status]}
              </span>
            </div>
            <h2 id="campaign-modal-title" className="campaign-title">
              {campaign.title}
            </h2>
            <p className="campaign-lead">{campaign.summary}</p>
          </header>

          <div className="campaign-layout">
            <div className="campaign-main">
              <section
                className="detail-card"
                aria-labelledby="funding-heading"
              >
                <div className="detail-card-head">
                  <h2 id="funding-heading">Funding progress</h2>
                  <span>
                    {formatEth(campaign.raisedEth)} of{' '}
                    {formatEth(campaign.targetEth)} ETH
                  </span>
                </div>

                <div className="detail-funding">
                  <div className="detail-amount">
                    <strong>{formatEth(campaign.raisedEth)} ETH</strong>
                    <span>
                      raised of {formatEth(campaign.targetEth)} ETH target
                    </span>
                  </div>
                  <span className="detail-percent">{progress}% funded</span>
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

                <dl className="detail-stats">
                  <div>
                    <dt>Target</dt>
                    <dd>{formatEth(campaign.targetEth)} ETH</dd>
                  </div>
                  <div>
                    <dt>Raised</dt>
                    <dd>{formatEth(campaign.raisedEth)} ETH</dd>
                  </div>
                  <div>
                    <dt>Released</dt>
                    <dd>{formatEth(campaign.releasedEth)} ETH</dd>
                  </div>
                  <div>
                    <dt>Remaining</dt>
                    <dd>{formatEth(remaining)} ETH</dd>
                  </div>
                </dl>
              </section>

              <section
                className="detail-card"
                aria-labelledby="milestones-heading"
              >
                <div className="detail-card-head">
                  <h2 id="milestones-heading">Milestones</h2>
                  <span>
                    {campaign.milestonesApproved} of{' '}
                    {campaign.milestonesTotal} approved
                  </span>
                </div>

                <div
                  className="progress-track"
                  role="progressbar"
                  aria-label={`${campaign.title} milestone progress`}
                  aria-valuemin={0}
                  aria-valuemax={100}
                  aria-valuenow={milestoneProgress}
                >
                  <span
                    className={`progress-fill${milestoneProgress === 100 ? ' progress-fill-complete' : ''}`}
                    style={{ width: `${milestoneProgress}%` }}
                  />
                </div>

                <p className="milestone-note">
                  {milestonesRemaining === 0
                    ? 'All milestones have been approved. The campaign is complete.'
                    : `${milestonesRemaining} milestone${milestonesRemaining === 1 ? '' : 's'} still need verifier approval before the remaining funds can be released.`}
                </p>
              </section>
            </div>

            <aside className="campaign-sidebar">
              <section className="detail-card" aria-labelledby="roles-heading">
                <h2 id="roles-heading">Campaign roles</h2>

                <dl className="role-list">
                  <div>
                    <dt>Creator</dt>
                    <dd>{campaign.creator}</dd>
                  </div>
                  <div>
                    <dt>Designated verifier</dt>
                    <dd>{campaign.verifier}</dd>
                  </div>
                  <div>
                    <dt>Funds recipient</dt>
                    <dd>{campaign.recipient}</dd>
                  </div>
                  <div>
                    <dt>Campaign ID</dt>
                    <dd>#{campaign.id}</dd>
                  </div>
                </dl>
              </section>

              <p className="detail-note">
                Demo campaign data shown until the frontend is connected to the
                deployed CauseChain contract on Base Sepolia.
              </p>
            </aside>
          </div>
        </div>
      </div>
    </div>
  )
}
