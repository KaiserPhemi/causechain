// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {CauseChain} from "../CauseChain.sol";

/// @dev Minimal subset of the Foundry cheatcode interface used by these tests.
interface Vm {
    function prank(address msgSender) external;
    function deal(address who, uint256 newBalance) external;
    function expectEmit(bool checkTopic1, bool checkTopic2, bool checkTopic3, bool checkData, address emitter) external;
    function expectRevert(bytes4 revertData) external;
    function expectRevert(bytes calldata revertData) external;
}

contract CauseChainTest {
    Vm private constant vm = Vm(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D);

    address private constant CREATOR = address(0xA11CE);
    address private constant VERIFIER = address(0xB0B);
    address private constant RECIPIENT = address(0xCAFE);
    address private constant DONOR = address(0xD0A0);
    address private constant SECOND_DONOR = address(0xD0A1);
    string private constant TITLE = "Solar micro-grid for Kigali";
    uint256 private constant TARGET = 20 ether;

    CauseChain private causeChain;

    function setUp() public {
        causeChain = new CauseChain();
        vm.deal(DONOR, 100 ether);
        vm.deal(SECOND_DONOR, 100 ether);
    }

    function _createCampaign() private returns (uint256 campaignId) {
        vm.prank(CREATOR);
        campaignId = causeChain.createCampaign(VERIFIER, RECIPIENT, TITLE, TARGET);
    }

    function _createMilestone(uint256 campaignId, uint256 amount, address recipient)
        private
        returns (uint256 milestoneId)
    {
        vm.prank(CREATOR);
        milestoneId = causeChain.createMilestone(campaignId, amount, recipient);
    }

    function _fundCampaign(uint256 campaignId, uint256 amount) private {
        vm.prank(DONOR);
        causeChain.contribute{value: amount}(campaignId);
    }

    function _approveMilestone(uint256 campaignId, uint256 milestoneId) private {
        vm.prank(VERIFIER);
        causeChain.approveMilestone(campaignId, milestoneId);
    }

    // ---------- Campaign creation ----------

    function testCreateCampaignStoresCampaign() public {
        vm.prank(CREATOR);
        uint256 campaignId = causeChain.createCampaign(VERIFIER, RECIPIENT, TITLE, TARGET);

        require(campaignId == 1, "unexpected campaign id");
        require(causeChain.campaignCount() == 1, "campaign count not updated");

        (
            address creator,
            address verifier,
            address recipient,
            string memory title,
            uint256 target,
            uint256 raised,
            uint256 released,
            CauseChain.CampaignStatus status
        ) = causeChain.campaigns(campaignId);

        require(creator == CREATOR, "creator mismatch");
        require(verifier == VERIFIER, "verifier mismatch");
        require(recipient == RECIPIENT, "recipient mismatch");
        require(keccak256(bytes(title)) == keccak256(bytes(TITLE)), "title mismatch");
        require(target == TARGET, "target mismatch");
        require(raised == 0, "raised should start at zero");
        require(released == 0, "released should start at zero");
        require(status == CauseChain.CampaignStatus.Funding, "status should be funding");
    }

    function testCreateCampaignEmitsCampaignCreated() public {
        vm.expectEmit(true, true, true, true, address(causeChain));
        emit CauseChain.CampaignCreated(1, CREATOR, VERIFIER, RECIPIENT, TITLE, TARGET);

        vm.prank(CREATOR);
        causeChain.createCampaign(VERIFIER, RECIPIENT, TITLE, TARGET);
    }

    function testCreateCampaignIncrementsIds() public {
        vm.prank(CREATOR);
        uint256 firstId = causeChain.createCampaign(VERIFIER, RECIPIENT, TITLE, TARGET);

        vm.prank(CREATOR);
        uint256 secondId = causeChain.createCampaign(VERIFIER, RECIPIENT, "Community coding lab in Lagos", 18.2 ether);

        require(firstId == 1, "first id mismatch");
        require(secondId == 2, "second id mismatch");
        require(causeChain.campaignCount() == 2, "campaign count mismatch");
    }

    function testRevertWhenVerifierIsZeroAddress() public {
        vm.prank(CREATOR);
        vm.expectRevert(CauseChain.ZeroVerifierAddress.selector);
        causeChain.createCampaign(address(0), RECIPIENT, TITLE, TARGET);
    }

    function testRevertWhenRecipientIsZeroAddress() public {
        vm.prank(CREATOR);
        vm.expectRevert(CauseChain.ZeroRecipientAddress.selector);
        causeChain.createCampaign(VERIFIER, address(0), TITLE, TARGET);
    }

    function testRevertWhenTitleIsEmpty() public {
        vm.prank(CREATOR);
        vm.expectRevert(CauseChain.EmptyCampaignTitle.selector);
        causeChain.createCampaign(VERIFIER, RECIPIENT, "", TARGET);
    }

    function testRevertWhenTargetIsZero() public {
        vm.prank(CREATOR);
        vm.expectRevert(CauseChain.ZeroFundingTarget.selector);
        causeChain.createCampaign(VERIFIER, RECIPIENT, TITLE, 0);
    }

    // ---------- Contributions ----------

    function testContributeUpdatesRaisedAmount() public {
        uint256 campaignId = _createCampaign();

        vm.prank(DONOR);
        causeChain.contribute{value: 1 ether}(campaignId);

        CauseChain.Campaign memory campaign = causeChain.getCampaign(campaignId);
        require(campaign.raised == 1 ether, "raised amount mismatch");
        require(address(causeChain).balance == 1 ether, "contract balance mismatch");
    }

    function testContributeAccumulatesFromMultipleDonors() public {
        uint256 campaignId = _createCampaign();

        vm.prank(DONOR);
        causeChain.contribute{value: 1 ether}(campaignId);

        vm.prank(SECOND_DONOR);
        causeChain.contribute{value: 2.5 ether}(campaignId);

        CauseChain.Campaign memory campaign = causeChain.getCampaign(campaignId);
        require(campaign.raised == 3.5 ether, "raised amount mismatch");
        require(address(causeChain).balance == 3.5 ether, "contract balance mismatch");
    }

    function testContributeEmitsContributionReceived() public {
        uint256 campaignId = _createCampaign();

        vm.expectEmit(true, true, false, true, address(causeChain));
        emit CauseChain.ContributionReceived(campaignId, DONOR, 1 ether, 1 ether);

        vm.prank(DONOR);
        causeChain.contribute{value: 1 ether}(campaignId);
    }

    function testContributeTransitionsToInProgressAtTarget() public {
        uint256 campaignId = _createCampaign();

        _fundCampaign(campaignId, TARGET);

        CauseChain.Campaign memory campaign = causeChain.getCampaign(campaignId);
        require(campaign.status == CauseChain.CampaignStatus.InProgress, "status should be in progress");
    }

    function testContributeRevertsForUnknownCampaign() public {
        vm.prank(DONOR);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.CampaignNotFound.selector, 99));
        causeChain.contribute{value: 1 ether}(99);
    }

    function testContributeRevertsForZeroValue() public {
        uint256 campaignId = _createCampaign();

        vm.prank(DONOR);
        vm.expectRevert(CauseChain.ZeroContribution.selector);
        causeChain.contribute{value: 0}(campaignId);
    }

    function testGetCampaignReturnsDetails() public {
        uint256 campaignId = _createCampaign();

        CauseChain.Campaign memory campaign = causeChain.getCampaign(campaignId);

        require(campaign.creator == CREATOR, "creator mismatch");
        require(campaign.verifier == VERIFIER, "verifier mismatch");
        require(campaign.recipient == RECIPIENT, "recipient mismatch");
        require(keccak256(bytes(campaign.title)) == keccak256(bytes(TITLE)), "title mismatch");
        require(campaign.target == TARGET, "target mismatch");
        require(campaign.raised == 0, "raised mismatch");
        require(campaign.released == 0, "released mismatch");
        require(campaign.status == CauseChain.CampaignStatus.Funding, "status mismatch");
        require(causeChain.campaignCount() == 1, "campaign count mismatch");
    }

    function testGetCampaignRevertsForUnknownCampaign() public {
        vm.expectRevert(abi.encodeWithSelector(CauseChain.CampaignNotFound.selector, 99));
        causeChain.getCampaign(99);
    }

    // ---------- Milestones ----------

    function testCreateMilestoneStoresAmountAndRecipient() public {
        uint256 campaignId = _createCampaign();

        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        require(milestoneId == 1, "unexpected milestone id");
        require(causeChain.milestoneCount(campaignId) == 1, "milestone count mismatch");
        require(causeChain.milestoneTotal(campaignId) == 5 ether, "milestone total mismatch");

        CauseChain.Milestone memory milestone = causeChain.getMilestone(campaignId, milestoneId);
        require(milestone.amount == 5 ether, "milestone amount mismatch");
        require(milestone.recipient == RECIPIENT, "milestone recipient mismatch");
        require(!milestone.evidenceSubmitted, "evidence should not be submitted");
        require(!milestone.approved, "milestone should not be approved");
        require(!milestone.released, "milestone should not be released");
    }

    function testCreateMilestoneEmitsMilestoneCreated() public {
        uint256 campaignId = _createCampaign();

        vm.expectEmit(true, true, true, true, address(causeChain));
        emit CauseChain.MilestoneCreated(campaignId, 1, CREATOR, RECIPIENT, 5 ether);

        vm.prank(CREATOR);
        causeChain.createMilestone(campaignId, 5 ether, RECIPIENT);
    }

    function testCreateMilestoneOnlyCreator() public {
        uint256 campaignId = _createCampaign();

        vm.prank(DONOR);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.OnlyCampaignCreator.selector, campaignId));
        causeChain.createMilestone(campaignId, 5 ether, RECIPIENT);
    }

    function testCreateMilestoneRejectsZeroAmount() public {
        uint256 campaignId = _createCampaign();

        vm.prank(CREATOR);
        vm.expectRevert(CauseChain.ZeroMilestoneAmount.selector);
        causeChain.createMilestone(campaignId, 0, RECIPIENT);
    }

    function testCreateMilestoneRejectsTotalAboveTarget() public {
        uint256 campaignId = _createCampaign();
        _createMilestone(campaignId, 15 ether, RECIPIENT);

        vm.prank(CREATOR);
        vm.expectRevert(
            abi.encodeWithSelector(CauseChain.MilestoneTotalExceedsTarget.selector, campaignId, 21 ether, TARGET)
        );
        causeChain.createMilestone(campaignId, 6 ether, RECIPIENT);
    }

    function testCreateMilestoneRevertsForUnknownCampaign() public {
        vm.prank(CREATOR);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.CampaignNotFound.selector, 99));
        causeChain.createMilestone(99, 5 ether, RECIPIENT);
    }

    function testGetMilestoneRevertsForUnknownMilestone() public {
        uint256 campaignId = _createCampaign();

        vm.expectRevert(abi.encodeWithSelector(CauseChain.MilestoneNotFound.selector, campaignId, 99));
        causeChain.getMilestone(campaignId, 99);
    }

    // ---------- Evidence ----------

    function testSubmitEvidenceStoresURI() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://milestone-evidence");

        CauseChain.Milestone memory milestone = causeChain.getMilestone(campaignId, milestoneId);
        require(
            keccak256(bytes(milestone.evidenceURI)) == keccak256(bytes("ipfs://milestone-evidence")),
            "evidence URI mismatch"
        );
        require(milestone.evidenceSubmitted, "evidence should be submitted");
    }

    function testSubmitEvidenceEmitsEvidenceSubmitted() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.expectEmit(true, true, true, true, address(causeChain));
        emit CauseChain.EvidenceSubmitted(campaignId, milestoneId, CREATOR, "ipfs://evidence");

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
    }

    function testSubmitEvidenceOnlyCreator() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(DONOR);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.OnlyCampaignCreator.selector, campaignId));
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
    }

    function testSubmitEvidenceRejectsEmptyURI() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        vm.expectRevert(CauseChain.EmptyEvidenceURI.selector);
        causeChain.submitEvidence(campaignId, milestoneId, "");
    }

    function testSubmitEvidenceRejectsApprovedMilestone() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        vm.prank(CREATOR);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.MilestoneAlreadyApproved.selector, campaignId, milestoneId));
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://replacement");
    }

    // ---------- Approval ----------

    function testApproveMilestoneOnlyVerifierAfterEvidence() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        CauseChain.Milestone memory milestone = causeChain.getMilestone(campaignId, milestoneId);
        require(milestone.approved, "milestone should be approved");
    }

    function testApproveMilestoneRejectsOtherAccounts() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");

        vm.prank(CREATOR);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.OnlyCampaignVerifier.selector, campaignId));
        causeChain.approveMilestone(campaignId, milestoneId);
    }

    function testApproveMilestoneRequiresEvidence() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(VERIFIER);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.EvidenceNotSubmitted.selector, campaignId, milestoneId));
        causeChain.approveMilestone(campaignId, milestoneId);
    }

    function testApproveMilestonePreventsDuplicateApproval() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        vm.prank(VERIFIER);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.MilestoneAlreadyApproved.selector, campaignId, milestoneId));
        causeChain.approveMilestone(campaignId, milestoneId);
    }

    function testApproveMilestoneCreditsRecipientWithdrawable() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        require(causeChain.withdrawable(campaignId, RECIPIENT) == 5 ether, "withdrawable balance mismatch");
        require(causeChain.approvedAmount(campaignId) == 5 ether, "approved amount mismatch");
        require(causeChain.approvedMilestones(campaignId) == 1, "approved milestone count mismatch");
    }

    function testApproveMilestoneEmitsMilestoneApproved() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");

        vm.expectEmit(true, true, true, true, address(causeChain));
        emit CauseChain.MilestoneApproved(campaignId, milestoneId, VERIFIER, RECIPIENT, 5 ether);

        vm.prank(VERIFIER);
        causeChain.approveMilestone(campaignId, milestoneId);
    }

    function testApproveMilestoneRevertsForUnknownMilestone() public {
        uint256 campaignId = _createCampaign();

        vm.prank(VERIFIER);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.MilestoneNotFound.selector, campaignId, 99));
        causeChain.approveMilestone(campaignId, 99);
    }

    // ---------- Withdrawals / release accounting ----------

    function testWithdrawReleasesApprovedFunds() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        _fundCampaign(campaignId, 10 ether);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        uint256 balanceBefore = RECIPIENT.balance;

        vm.prank(RECIPIENT);
        uint256 amount = causeChain.withdraw(campaignId);

        CauseChain.Campaign memory campaign = causeChain.getCampaign(campaignId);

        require(amount == 5 ether, "withdrawn amount mismatch");
        require(RECIPIENT.balance == balanceBefore + 5 ether, "recipient balance mismatch");
        require(campaign.released == 5 ether, "released mismatch");
        require(causeChain.withdrawable(campaignId, RECIPIENT) == 0, "withdrawable should be cleared");
        require(address(causeChain).balance == 5 ether, "contract balance mismatch");
    }

    function testWithdrawMarksMilestoneReleased() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        _fundCampaign(campaignId, 5 ether);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        vm.prank(RECIPIENT);
        causeChain.withdraw(campaignId);

        CauseChain.Milestone memory milestone = causeChain.getMilestone(campaignId, milestoneId);
        require(milestone.released, "milestone should be released");
    }

    function testWithdrawRevertsWhenNothingCredited() public {
        uint256 campaignId = _createCampaign();
        _fundCampaign(campaignId, 5 ether);

        vm.prank(DONOR);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.NothingToWithdraw.selector, campaignId));
        causeChain.withdraw(campaignId);
    }

    function testWithdrawPreventsDuplicateRelease() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        _fundCampaign(campaignId, 5 ether);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        vm.prank(RECIPIENT);
        causeChain.withdraw(campaignId);

        vm.prank(RECIPIENT);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.NothingToWithdraw.selector, campaignId));
        causeChain.withdraw(campaignId);
    }

    function testWithdrawPreventsOverRelease() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        _fundCampaign(campaignId, 1 ether);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        vm.prank(RECIPIENT);
        vm.expectRevert(
            abi.encodeWithSelector(CauseChain.InsufficientCampaignFunds.selector, campaignId, 1 ether, 5 ether)
        );
        causeChain.withdraw(campaignId);
    }

    function testWithdrawEmitsFundsReleased() public {
        uint256 campaignId = _createCampaign();
        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        _fundCampaign(campaignId, 5 ether);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        vm.expectEmit(true, true, false, true, address(causeChain));
        emit CauseChain.FundsReleased(campaignId, RECIPIENT, 5 ether, 5 ether);

        vm.prank(RECIPIENT);
        causeChain.withdraw(campaignId);
    }

    function testWithdrawCompletesCampaignWhenAllMilestonesReleased() public {
        vm.prank(CREATOR);
        uint256 campaignId = causeChain.createCampaign(VERIFIER, RECIPIENT, TITLE, 5 ether);

        uint256 milestoneId = _createMilestone(campaignId, 5 ether, RECIPIENT);

        _fundCampaign(campaignId, 5 ether);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, milestoneId, "ipfs://evidence");
        _approveMilestone(campaignId, milestoneId);

        vm.prank(RECIPIENT);
        causeChain.withdraw(campaignId);

        CauseChain.Campaign memory campaign = causeChain.getCampaign(campaignId);
        require(campaign.status == CauseChain.CampaignStatus.Completed, "campaign should be completed");
    }

    function testWithdrawAccumulatesAcrossApprovedMilestones() public {
        uint256 campaignId = _createCampaign();
        uint256 firstMilestone = _createMilestone(campaignId, 3 ether, RECIPIENT);
        uint256 secondMilestone = _createMilestone(campaignId, 2 ether, RECIPIENT);

        _fundCampaign(campaignId, 5 ether);

        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, firstMilestone, "ipfs://one");
        vm.prank(CREATOR);
        causeChain.submitEvidence(campaignId, secondMilestone, "ipfs://two");

        _approveMilestone(campaignId, firstMilestone);
        _approveMilestone(campaignId, secondMilestone);

        require(causeChain.withdrawable(campaignId, RECIPIENT) == 5 ether, "credited balance mismatch");

        vm.prank(RECIPIENT);
        uint256 amount = causeChain.withdraw(campaignId);

        require(amount == 5 ether, "withdrawn amount mismatch");

        CauseChain.Milestone memory milestoneOne = causeChain.getMilestone(campaignId, firstMilestone);
        CauseChain.Milestone memory milestoneTwo = causeChain.getMilestone(campaignId, secondMilestone);

        require(milestoneOne.released, "first milestone should be released");
        require(milestoneTwo.released, "second milestone should be released");
    }

    function testWithdrawRevertsForUnknownCampaign() public {
        vm.prank(RECIPIENT);
        vm.expectRevert(abi.encodeWithSelector(CauseChain.CampaignNotFound.selector, 99));
        causeChain.withdraw(99);
    }
}
