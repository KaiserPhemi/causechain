// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title CauseChain
/// @notice Milestone-based community funding with verifier-approved releases.
/// @dev All amounts are denominated in wei.
contract CauseChain {
    /// @notice Lifecycle state of a campaign.
    enum CampaignStatus {
        Funding,
        InProgress,
        Completed,
        Cancelled
    }

    /// @notice A community funding campaign.
    struct Campaign {
        address creator;
        address verifier;
        address recipient;
        string title;
        uint256 target;
        uint256 raised;
        uint256 released;
        CampaignStatus status;
    }

    /// @notice A milestone that a verifier can approve for release.
    struct Milestone {
        string evidenceURI;
        uint256 amount;
        address recipient;
        bool evidenceSubmitted;
        bool approved;
        bool released;
    }

    /// @notice Number of campaigns created. Also the ID of the latest campaign.
    uint256 public campaignCount;

    /// @notice Campaign data by ID. Campaign IDs start at 1.
    mapping(uint256 campaignId => Campaign campaign) public campaigns;

    /// @dev Milestones by campaign ID. Milestone IDs are 1-based array indexes.
    mapping(uint256 campaignId => Milestone[] milestones) private _milestones;

    /// @notice Total amount reserved across a campaign's milestones, in wei.
    mapping(uint256 campaignId => uint256 amount) public milestoneTotal;

    /// @notice Total approved (but not necessarily released) milestone amount, in wei.
    mapping(uint256 campaignId => uint256 amount) public approvedAmount;

    /// @notice Number of milestones approved for a campaign.
    mapping(uint256 campaignId => uint256 count) public approvedMilestones;

    /// @notice Funds credited to a recipient and available to withdraw, in wei.
    mapping(uint256 campaignId => mapping(address recipient => uint256 amount)) public withdrawable;

    uint256 private constant NOT_ENTERED = 1;
    uint256 private constant ENTERED = 2;
    uint256 private _reentrancyStatus = NOT_ENTERED;

    /// @notice Emitted when a new campaign is created.
    /// @param campaignId The ID assigned to the campaign.
    /// @param creator The account that created the campaign.
    /// @param verifier The account responsible for approving milestone evidence.
    /// @param recipient The account that receives approved funds.
    /// @param title The campaign title.
    /// @param target The funding target in wei.
    event CampaignCreated(
        uint256 indexed campaignId,
        address indexed creator,
        address verifier,
        address indexed recipient,
        string title,
        uint256 target
    );

    /// @notice Emitted when a donor contributes to a campaign.
    /// @param campaignId The campaign that received the contribution.
    /// @param donor The account that sent the contribution.
    /// @param amount The amount contributed in wei.
    /// @param totalRaised The campaign's total raised amount after this contribution.
    event ContributionReceived(uint256 indexed campaignId, address indexed donor, uint256 amount, uint256 totalRaised);

    /// @notice Emitted when the creator adds a milestone.
    /// @param campaignId The campaign that owns the milestone.
    /// @param milestoneId The ID assigned to the milestone.
    /// @param creator The account that added the milestone.
    /// @param recipient The account that will receive the milestone amount.
    /// @param amount The amount reserved for the milestone in wei.
    event MilestoneCreated(
        uint256 indexed campaignId,
        uint256 indexed milestoneId,
        address indexed creator,
        address recipient,
        uint256 amount
    );

    /// @notice Emitted when the creator submits evidence for a milestone.
    /// @param campaignId The campaign that owns the milestone.
    /// @param milestoneId The milestone receiving evidence.
    /// @param submitter The account that submitted the evidence.
    /// @param evidenceURI The URI pointing to the evidence.
    event EvidenceSubmitted(
        uint256 indexed campaignId, uint256 indexed milestoneId, address indexed submitter, string evidenceURI
    );

    /// @notice Emitted when the verifier approves a milestone.
    /// @param campaignId The campaign that owns the milestone.
    /// @param milestoneId The approved milestone.
    /// @param verifier The account that approved the milestone.
    /// @param recipient The account credited with the milestone amount.
    /// @param amount The amount credited for withdrawal in wei.
    event MilestoneApproved(
        uint256 indexed campaignId,
        uint256 indexed milestoneId,
        address indexed verifier,
        address recipient,
        uint256 amount
    );

    /// @notice Emitted when a recipient withdraws approved funds.
    /// @param campaignId The campaign releasing the funds.
    /// @param recipient The account receiving the funds.
    /// @param amount The amount released in wei.
    /// @param totalReleased The campaign's total released amount after withdrawal.
    event FundsReleased(uint256 indexed campaignId, address indexed recipient, uint256 amount, uint256 totalReleased);

    /// @notice The verifier address must not be the zero address.
    error ZeroVerifierAddress();

    /// @notice The recipient address must not be the zero address.
    error ZeroRecipientAddress();

    /// @notice The campaign title must not be empty.
    error EmptyCampaignTitle();

    /// @notice The funding target must be greater than zero.
    error ZeroFundingTarget();

    /// @notice The campaign does not exist.
    error CampaignNotFound(uint256 campaignId);

    /// @notice The campaign cannot accept this action in its current status.
    error CampaignNotActive(uint256 campaignId);

    /// @notice A contribution must send a non-zero amount of ETH.
    error ZeroContribution();

    /// @notice Only the campaign creator can perform this action.
    error OnlyCampaignCreator(uint256 campaignId);

    /// @notice Only the campaign verifier can perform this action.
    error OnlyCampaignVerifier(uint256 campaignId);

    /// @notice The milestone does not exist.
    error MilestoneNotFound(uint256 campaignId, uint256 milestoneId);

    /// @notice A milestone must reserve a non-zero amount.
    error ZeroMilestoneAmount();

    /// @notice Milestone amounts cannot exceed the campaign target.
    error MilestoneTotalExceedsTarget(uint256 campaignId, uint256 requestedTotal, uint256 target);

    /// @notice The evidence URI must not be empty.
    error EmptyEvidenceURI();

    /// @notice A milestone cannot be approved before evidence is submitted.
    error EvidenceNotSubmitted(uint256 campaignId, uint256 milestoneId);

    /// @notice A milestone cannot be approved more than once.
    error MilestoneAlreadyApproved(uint256 campaignId, uint256 milestoneId);

    /// @notice The campaign has not raised enough to cover the withdrawal.
    error InsufficientCampaignFunds(uint256 campaignId, uint256 available, uint256 requested);

    /// @notice The recipient has no approved funds to withdraw.
    error NothingToWithdraw(uint256 campaignId);

    /// @notice The ETH transfer to the recipient failed.
    error WithdrawalFailed(uint256 campaignId, uint256 amount);

    /// @notice Reentrant withdrawal call detected.
    error ReentrantCall();

    modifier nonReentrant() {
        if (_reentrancyStatus == ENTERED) revert ReentrantCall();
        _reentrancyStatus = ENTERED;
        _;
        _reentrancyStatus = NOT_ENTERED;
    }

    /// @notice Create a new funding campaign.
    /// @param verifier The account responsible for approving milestone evidence.
    /// @param recipient The account that will receive approved funds.
    /// @param title The campaign title.
    /// @param target The funding target in wei.
    /// @return campaignId The ID assigned to the new campaign.
    function createCampaign(address verifier, address recipient, string calldata title, uint256 target)
        external
        returns (uint256 campaignId)
    {
        if (verifier == address(0)) revert ZeroVerifierAddress();
        if (recipient == address(0)) revert ZeroRecipientAddress();
        if (bytes(title).length == 0) revert EmptyCampaignTitle();
        if (target == 0) revert ZeroFundingTarget();

        campaignId = ++campaignCount;

        campaigns[campaignId] = Campaign({
            creator: msg.sender,
            verifier: verifier,
            recipient: recipient,
            title: title,
            target: target,
            raised: 0,
            released: 0,
            status: CampaignStatus.Funding
        });

        emit CampaignCreated({
            campaignId: campaignId,
            creator: msg.sender,
            verifier: verifier,
            recipient: recipient,
            title: title,
            target: target
        });
    }

    /// @notice Add a milestone to a campaign while it is still active.
    /// @param campaignId The campaign that will own the milestone.
    /// @param amount The amount reserved for the milestone in wei.
    /// @param recipient The account that will receive the milestone amount.
    /// @return milestoneId The ID assigned to the milestone.
    function createMilestone(uint256 campaignId, uint256 amount, address recipient)
        external
        returns (uint256 milestoneId)
    {
        Campaign storage campaign = _requireCampaign(campaignId);

        if (msg.sender != campaign.creator) {
            revert OnlyCampaignCreator(campaignId);
        }

        _requireActive(campaignId, campaign);

        if (recipient == address(0)) revert ZeroRecipientAddress();
        if (amount == 0) revert ZeroMilestoneAmount();

        uint256 requestedTotal = milestoneTotal[campaignId] + amount;
        if (requestedTotal > campaign.target) {
            revert MilestoneTotalExceedsTarget(campaignId, requestedTotal, campaign.target);
        }

        milestoneTotal[campaignId] = requestedTotal;

        _milestones[campaignId].push(
            Milestone({
                evidenceURI: "",
                amount: amount,
                recipient: recipient,
                evidenceSubmitted: false,
                approved: false,
                released: false
            })
        );

        milestoneId = _milestones[campaignId].length;

        emit MilestoneCreated(campaignId, milestoneId, msg.sender, recipient, amount);
    }

    /// @notice Contribute ETH to an active campaign.
    /// @param campaignId The ID of the campaign to contribute to.
    function contribute(uint256 campaignId) external payable {
        Campaign storage campaign = _requireCampaign(campaignId);

        _requireActive(campaignId, campaign);

        if (msg.value == 0) revert ZeroContribution();

        campaign.raised += msg.value;

        if (campaign.status == CampaignStatus.Funding && campaign.raised >= campaign.target) {
            campaign.status = CampaignStatus.InProgress;
        }

        emit ContributionReceived({
            campaignId: campaignId, donor: msg.sender, amount: msg.value, totalRaised: campaign.raised
        });
    }

    /// @notice Submit or update evidence for a milestone. Only the creator can submit.
    /// @param campaignId The campaign that owns the milestone.
    /// @param milestoneId The milestone receiving evidence.
    /// @param evidenceURI The URI pointing to the evidence.
    function submitEvidence(uint256 campaignId, uint256 milestoneId, string calldata evidenceURI) external {
        Campaign storage campaign = _requireCampaign(campaignId);

        if (msg.sender != campaign.creator) {
            revert OnlyCampaignCreator(campaignId);
        }

        _requireActive(campaignId, campaign);

        Milestone storage milestone = _requireMilestone(campaignId, milestoneId);

        if (milestone.approved) {
            revert MilestoneAlreadyApproved(campaignId, milestoneId);
        }

        if (bytes(evidenceURI).length == 0) revert EmptyEvidenceURI();

        milestone.evidenceURI = evidenceURI;
        milestone.evidenceSubmitted = true;

        emit EvidenceSubmitted(campaignId, milestoneId, msg.sender, evidenceURI);
    }

    /// @notice Approve a milestone and credit its amount to the milestone recipient.
    /// @param campaignId The campaign that owns the milestone.
    /// @param milestoneId The milestone to approve.
    function approveMilestone(uint256 campaignId, uint256 milestoneId) external {
        Campaign storage campaign = _requireCampaign(campaignId);

        if (msg.sender != campaign.verifier) {
            revert OnlyCampaignVerifier(campaignId);
        }

        _requireActive(campaignId, campaign);

        Milestone storage milestone = _requireMilestone(campaignId, milestoneId);

        if (!milestone.evidenceSubmitted) {
            revert EvidenceNotSubmitted(campaignId, milestoneId);
        }
        if (milestone.approved) {
            revert MilestoneAlreadyApproved(campaignId, milestoneId);
        }

        milestone.approved = true;
        approvedAmount[campaignId] += milestone.amount;
        approvedMilestones[campaignId] += 1;
        withdrawable[campaignId][milestone.recipient] += milestone.amount;

        if (campaign.status == CampaignStatus.Funding) {
            campaign.status = CampaignStatus.InProgress;
        }

        emit MilestoneApproved(campaignId, milestoneId, msg.sender, milestone.recipient, milestone.amount);
    }

    /// @notice Withdraw all approved funds credited to the caller for a campaign.
    /// @dev The caller must have a credited balance. Reverts rather than paying out
    ///      more than the campaign has actually raised.
    /// @param campaignId The campaign releasing the funds.
    /// @return amount The amount released in wei.
    function withdraw(uint256 campaignId) external nonReentrant returns (uint256 amount) {
        Campaign storage campaign = _requireCampaign(campaignId);

        amount = withdrawable[campaignId][msg.sender];
        if (amount == 0) revert NothingToWithdraw(campaignId);

        uint256 available = campaign.raised - campaign.released;
        if (amount > available) {
            revert InsufficientCampaignFunds(campaignId, available, amount);
        }

        // Checks-effects-interactions: clear the balance before transferring.
        withdrawable[campaignId][msg.sender] = 0;
        campaign.released += amount;
        _markMilestonesReleased(campaignId, msg.sender);

        emit FundsReleased(campaignId, msg.sender, amount, campaign.released);

        // The nonReentrant guard blocks reentrant calls into this function.
        // forge-lint: disable-next-line(reentrancy-eth)
        (bool success,) = payable(msg.sender).call{value: amount}("");
        if (!success) revert WithdrawalFailed(campaignId, amount);

        if (milestoneTotal[campaignId] > 0 && campaign.released == milestoneTotal[campaignId]) {
            campaign.status = CampaignStatus.Completed;
        }
    }

    /// @notice Read the full details of a campaign.
    /// @param campaignId The ID of the campaign to read.
    /// @return campaign The campaign details.
    function getCampaign(uint256 campaignId) external view returns (Campaign memory campaign) {
        return _requireCampaign(campaignId);
    }

    /// @notice Read the number of milestones for a campaign.
    /// @param campaignId The ID of the campaign to read.
    /// @return count The number of milestones.
    function milestoneCount(uint256 campaignId) external view returns (uint256 count) {
        _requireCampaign(campaignId);
        return _milestones[campaignId].length;
    }

    /// @notice Read all milestones for a campaign.
    /// @param campaignId The ID of the campaign to read.
    /// @return milestones The campaign milestones.
    function getMilestones(uint256 campaignId) external view returns (Milestone[] memory milestones) {
        _requireCampaign(campaignId);
        return _milestones[campaignId];
    }

    /// @notice Read a single milestone.
    /// @param campaignId The campaign that owns the milestone.
    /// @param milestoneId The ID of the milestone to read.
    /// @return milestone The milestone details.
    function getMilestone(uint256 campaignId, uint256 milestoneId) external view returns (Milestone memory milestone) {
        _requireCampaign(campaignId);
        return _requireMilestone(campaignId, milestoneId);
    }

    function _requireCampaign(uint256 campaignId) private view returns (Campaign storage campaign) {
        if (campaignId == 0 || campaignId > campaignCount) {
            revert CampaignNotFound(campaignId);
        }

        return campaigns[campaignId];
    }

    function _requireActive(uint256 campaignId, Campaign storage campaign) private view {
        if (campaign.status != CampaignStatus.Funding && campaign.status != CampaignStatus.InProgress) {
            revert CampaignNotActive(campaignId);
        }
    }

    function _requireMilestone(uint256 campaignId, uint256 milestoneId)
        private
        view
        returns (Milestone storage milestone)
    {
        if (milestoneId == 0 || milestoneId > _milestones[campaignId].length) {
            revert MilestoneNotFound(campaignId, milestoneId);
        }

        return _milestones[campaignId][milestoneId - 1];
    }

    function _markMilestonesReleased(uint256 campaignId, address recipient) private {
        Milestone[] storage milestones = _milestones[campaignId];
        uint256 length = milestones.length;

        for (uint256 i = 0; i < length; i++) {
            Milestone storage milestone = milestones[i];

            if (milestone.recipient == recipient && milestone.approved && !milestone.released) {
                milestone.released = true;
            }
        }
    }
}
