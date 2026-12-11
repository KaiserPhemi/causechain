import { CampaignList } from '../components/CampaignList'
import { placeholderCampaigns } from '../data/campaigns'
import { formatEth } from '../lib/format'

const steps = [
  {
    role: 'Donor',
    title: 'Contribute test ETH',
    copy: 'Choose a campaign and back it with test ETH. Contributions stay in the campaign escrow until milestones are approved.',
  },
  {
    role: 'Verifier',
    title: 'Approve milestone evidence',
    copy: 'The designated verifier reviews evidence for each milestone and approves the release on-chain.',
  },
  {
    role: 'Recipient',
    title: 'Withdraw approved funds',
    copy: 'Recipients withdraw only the approved milestone amount. Every contribution and release is visible on Base Sepolia.',
  },
]

interface HomePageProps {
  onViewCampaign: (campaignId: number) => void
}

export function HomePage({ onViewCampaign }: HomePageProps) {
  const totalRaised = placeholderCampaigns.reduce(
    (sum, campaign) => sum + campaign.raisedEth,
    0,
  )
  const milestonesApproved = placeholderCampaigns.reduce(
    (sum, campaign) => sum + campaign.milestonesApproved,
    0,
  )
  const milestonesTotal = placeholderCampaigns.reduce(
    (sum, campaign) => sum + campaign.milestonesTotal,
    0,
  )
  const approvalRate =
    milestonesTotal > 0
      ? Math.round((milestonesApproved / milestonesTotal) * 100)
      : 0

  return (
    <main>
      <section id="top" className="hero">
        <div className="container hero-grid">
          <div>
            <span className="eyebrow">
              <span className="eyebrow-dot" aria-hidden="true" />
              Transparent funding on Base Sepolia
            </span>

            <h1>
              Fund causes.
              <br />
              <span>Unlock funds by milestone.</span>
            </h1>

            <p className="hero-lead">
              CauseChain lets donors back community projects with test ETH. A
              designated verifier checks each milestone, and recipients withdraw
              only after the evidence is approved.
            </p>

            <div className="hero-actions">
              <a className="button button-primary" href="#campaigns">
                Explore campaigns
              </a>
              <a className="button button-ghost" href="#how-it-works">
                How it works
              </a>
            </div>

            <ul className="hero-points">
              <li>
                <span className="check" aria-hidden="true">
                  &#10003;
                </span>
                Milestone-based escrow
              </li>
              <li>
                <span className="check" aria-hidden="true">
                  &#10003;
                </span>
                Verifier-approved releases
              </li>
              <li>
                <span className="check" aria-hidden="true">
                  &#10003;
                </span>
                On-chain transparency
              </li>
            </ul>
          </div>

          <aside className="hero-panel" aria-label="Funding snapshot">
            <div className="panel-head">
              <div>
                <p className="panel-kicker">Funding snapshot</p>
                <h2 className="panel-title">Community funding so far</h2>
              </div>
              <span className="data-pill">Demo data</span>
            </div>

            <div className="panel-stats">
              <div className="panel-stat">
                <strong>{formatEth(totalRaised)} ETH</strong>
                <span>Total contributed</span>
              </div>
              <div className="panel-stat">
                <strong>{placeholderCampaigns.length}</strong>
                <span>Open campaigns</span>
              </div>
              <div className="panel-stat">
                <strong>
                  {milestonesApproved}/{milestonesTotal}
                </strong>
                <span>Milestones approved</span>
              </div>
            </div>

            <div className="panel-progress">
              <div className="panel-progress-head">
                <span>Milestone approval rate</span>
                <strong>{approvalRate}%</strong>
              </div>
              <div
                className="progress-track"
                role="progressbar"
                aria-label="Milestone approval rate"
                aria-valuemin={0}
                aria-valuemax={100}
                aria-valuenow={approvalRate}
              >
                <span
                  className="progress-fill"
                  style={{ width: `${approvalRate}%` }}
                />
              </div>
            </div>
          </aside>
        </div>
      </section>

      <section id="how-it-works" className="section">
        <div className="container">
          <div className="section-heading">
            <div>
              <p className="section-kicker">How it works</p>
              <h2>Every release follows the evidence</h2>
              <p>
                Donors fund the campaign up front, but recipients can only
                withdraw milestone by milestone after the verifier signs off.
              </p>
            </div>
          </div>

          <ol className="steps-grid">
            {steps.map((step, index) => (
              <li className="step-card" key={step.role}>
                <div className="step-top">
                  <span className="step-number">{index + 1}</span>
                  <span className="step-role">{step.role}</span>
                </div>
                <h3>{step.title}</h3>
                <p>{step.copy}</p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      <section id="campaigns" className="section campaigns-section">
        <div className="container">
          <div className="section-heading">
            <div>
              <p className="section-kicker">Explore</p>
              <h2>Active campaigns</h2>
              <p>
                Placeholder campaigns shown while the CauseChain contract is
                being built. On-chain data will replace these soon.
              </p>
            </div>
            <span className="data-pill">Demo data</span>
          </div>

          <CampaignList
            campaigns={placeholderCampaigns}
            onViewCampaign={onViewCampaign}
          />
        </div>
      </section>
    </main>
  )
}
