# CauseChain contracts

Smart contracts for CauseChain, a milestone-based community funding application
on Base Sepolia.

## Development

The project uses [Foundry](https://book.getfoundry.sh/).

```sh
forge build
forge test
```

## Campaign creation

`createCampaign(verifier, recipient, title, target)` creates a campaign owned by
`msg.sender`, validates the inputs, stores the campaign, and emits
`CampaignCreated`.

## Contributions

`contribute(campaignId)` accepts test ETH for a campaign that is still accepting
funds. It increases the campaign's `raised` amount and emits
`ContributionReceived`.

Contributions are rejected for unknown campaigns, inactive campaigns, and
zero-value transfers.

## Milestones

The campaign creator calls `createMilestone(campaignId, amount, recipient)` to
allocate a milestone amount to a recipient. Milestone allocations are limited
by the campaign target.

The creator calls `submitEvidence(campaignId, milestoneId, evidenceURI)` to attach
completion evidence. The designated campaign verifier is the only account that
can call `approveMilestone(campaignId, milestoneId)` after evidence is submitted.

## Fund release accounting

Approving a milestone credits its amount to the milestone recipient's
withdrawable balance:

- `withdrawable(campaignId, recipient)` tracks the credited amount.
- `approvedAmount(campaignId)` tracks the total approved milestone amount.
- `approvedMilestones(campaignId)` tracks how many milestones were approved.

The credited recipient calls `withdraw(campaignId)` to release the full
credited balance. Withdrawals:

- Are rejected for accounts with no credited balance.
- Are rejected if the amount would exceed the ETH the campaign has actually
  raised (`InsufficientCampaignFunds`).
- Clear the balance before transferring, so the same funds cannot be released
  twice.
- Mark the corresponding milestones as `released`.
- Move the campaign to `Completed` once every milestone amount has been
  released.

Milestones cannot be approved twice, and only the campaign verifier can approve
them. `CampaignNotActive` blocks contributions, evidence, and approvals once a
campaign is `Completed` or `Cancelled`.

## Events

- `CampaignCreated`
- `ContributionReceived`
- `MilestoneCreated`
- `EvidenceSubmitted`
- `MilestoneApproved`
- `FundsReleased`

## Reads

- `campaignCount()` returns the number of campaigns created.
- `campaigns(campaignId)` is the public mapping getter.
- `getCampaign(campaignId)` returns the full campaign struct and reverts if the
  campaign does not exist.
- `milestoneCount(campaignId)` returns the number of milestones in a campaign.
- `getMilestones(campaignId)` returns every milestone for a campaign.
- `getMilestone(campaignId, milestoneId)` returns a milestone and reverts if it
  does not exist.
- `milestoneTotal(campaignId)`, `approvedAmount(campaignId)`,
  `approvedMilestones(campaignId)`, and `withdrawable(campaignId, recipient)`
  expose release accounting.
