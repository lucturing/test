require 'rails_helper'

RSpec.describe Activity::Manager do
  let(:event) { ActivityEvent.new }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'PROCESSORS' do
    it 'has the correct processor for account_application_reminder' do
      expect(
        Activity::Manager::PROCESSORS[:account_application_reminder]
      ).to eq Activity::AccountApplications::Reminder
    end

    it 'has the correct processor for manual_review_documentation_needed' do
      expect(
        Activity::Manager::PROCESSORS[:manual_review_documentation_needed]
      ).to eq Activity::AccountApplications::ManualReview::DocumentationNeeded
    end

    it 'has the correct processor for account_card_on_its_way' do
      expect(
        Activity::Manager::PROCESSORS[:account_card_on_its_way]
      ).to eq Activity::Accounts::CardOnItsWay
    end

    it 'has the correct processor for account_approved' do
      expect(
        Activity::Manager::PROCESSORS[:account_approved]
      ).to eq Activity::Accounts::Approved
    end

    it 'has the correct processor for account_denied' do
      expect(
        Activity::Manager::PROCESSORS[:account_denied]
      ).to eq Activity::Accounts::Denied
    end

    it 'has the correct processor for account_not_yet_funded' do
      expect(
        Activity::Manager::PROCESSORS[:account_not_yet_funded]
      ).to eq Activity::Accounts::AccountNotYetFunded
    end

    it 'has the correct processor for add_anniversary' do
      expect(
        Activity::Manager::PROCESSORS[:add_anniversary]
      ).to eq Activity::Users::AddAnniversary
    end

    it 'has the correct processor for anniversary' do
      expect(
        Activity::Manager::PROCESSORS[:anniversary]
      ).to eq Activity::Users::Anniversary
    end

    it 'has the correct processor for balance_update' do
      expect(
        Activity::Manager::PROCESSORS[:balance_update]
      ).to eq Activity::Accounts::BalanceUpdate
    end

    it 'has the correct processor for birthday' do
      expect(
        Activity::Manager::PROCESSORS[:birthday]
      ).to eq Activity::Users::Birthday
    end

    it 'has the correct processor for bill_reserve_changed' do
      expect(
        Activity::Manager::PROCESSORS[:bill_reserve_changed]
      ).to eq Activity::Accounts::BillReserveChanged
    end

    it 'has the correct processor for book_transfer_processed' do
      expect(
        Activity::Manager::PROCESSORS[:book_transfer_processed]
      ).to eq Activity::Transfers::BookProcessed
    end

    it 'has the correct processor for card_activated' do
      expect(
        Activity::Manager::PROCESSORS[:card_activated]
      ).to eq Activity::Cards::Activated
    end

    it 'has the correct processor for card_damaged' do
      expect(
        Activity::Manager::PROCESSORS[:card_damaged]
      ).to eq Activity::Cards::Damaged
    end

    it 'has the correct processor for card_frozen' do
      expect(
        Activity::Manager::PROCESSORS[:card_frozen]
      ).to eq Activity::Cards::Frozen
    end

    it 'has the correct processor for card_lost' do
      expect(
        Activity::Manager::PROCESSORS[:card_lost]
      ).to eq Activity::Cards::Lost
    end

    it 'has the correct processor for card_stolen' do
      expect(
        Activity::Manager::PROCESSORS[:card_stolen]
      ).to eq Activity::Cards::Stolen
    end

    it 'has the correct processor for card_unfrozen' do
      expect(
        Activity::Manager::PROCESSORS[:card_unfrozen]
      ).to eq Activity::Cards::Unfrozen
    end

    it 'has the correct processor for card_attrition' do
      expect(
        Activity::Manager::PROCESSORS[:card_attrition]
      ).to eq Activity::Cards::Attrition
    end

    it 'has the correct processor for check_deposit_error' do
      expect(
        Activity::Manager::PROCESSORS[:check_deposit_error]
      ).to eq Activity::CheckDeposits::DepositError
    end

    it 'has the correct processor for check_deposit_returned' do
      expect(
        Activity::Manager::PROCESSORS[:check_deposit_returned]
      ).to eq Activity::CheckDeposits::ReturnedError
    end

    it 'has the correct processor for check_deposit_returned_error' do
      expect(
        Activity::Manager::PROCESSORS[:check_deposit_returned_error]
      ).to eq Activity::CheckDeposits::ReturnedError
    end

    it 'has the correct processor for check_deposit_submitted' do
      expect(
        Activity::Manager::PROCESSORS[:check_deposit_submitted]
      ).to eq Activity::CheckDeposits::Submitted
    end

    it 'has the correct processor for conflicting_card_rule' do
      expect(
        Activity::Manager::PROCESSORS[:conflicting_card_rule]
      ).to eq Activity::Transactions::ConflictingCardRule
    end

    it 'has the correct processor for counterparty_unlinked' do
      expect(
        Activity::Manager::PROCESSORS[:counterparty_unlinked]
      ).to eq Activity::Counterparties::Unlinked
    end

    it 'has the correct processor for external_account_no_data' do
      expect(
        Activity::Manager::PROCESSORS[:external_account_no_data]
      ).to eq Activity::ExternalAccounts::NoData
    end

    it 'has the correct processor for external_account_unlinked' do
      expect(
        Activity::Manager::PROCESSORS[:external_account_unlinked]
      ).to eq Activity::ExternalAccounts::Unlinked
    end

    it 'has the correct processor for direct_deposit_reminder' do
      expect(
        Activity::Manager::PROCESSORS[:direct_deposit_reminder]
      ).to eq Activity::Accounts::DirectDeposit::Reminder
    end

    it 'has the correct processor for funding_ach_processed' do
      expect(
        Activity::Manager::PROCESSORS[:funding_ach_processed]
      ).to eq Activity::Transfers::FundingAchProcessed
    end

    it 'has the correct processor for goal_recurring_transfer_created' do
      expect(
        Activity::Manager::PROCESSORS[:goal_recurring_transfer_created]
      ).to eq Activity::Goals::RecurringTransferCreated
    end

    it 'has the correct processor for goal_target_reached' do
      expect(
        Activity::Manager::PROCESSORS[:goal_target_reached]
      ).to eq Activity::Goals::TargetReached
    end

    it 'has the correct processor for goal_milestone_reached' do
      expect(
        Activity::Manager::PROCESSORS[:goal_milestone_reached]
      ).to eq Activity::Goals::MilestoneReached
    end

    it 'has the correct processor for goal_updated' do
      expect(
        Activity::Manager::PROCESSORS[
          :goal_target_date_and_or_target_amount_updated
        ]
      ).to eq Activity::Goals::GoalUpdated
    end

    it 'has the correct processor for holiday_new_years_day' do
      expect(
        Activity::Manager::PROCESSORS[:holiday_new_years_day]
      ).to eq Activity::Holidays::NewYearsDay
    end

    it 'has the correct processor for holiday_valentines_day' do
      expect(
        Activity::Manager::PROCESSORS[:holiday_valentines_day]
      ).to eq Activity::Holidays::ValentinesDay
    end

    it 'has the correct processor for interest_payout' do
      expect(
        Activity::Manager::PROCESSORS[:interest_payout]
      ).to eq Activity::Transactions::InterestPayout
    end

    it 'has the correct processor for link_micro_deposits' do
      expect(
        Activity::Manager::PROCESSORS[:link_micro_deposits]
      ).to eq Activity::Counterparties::VerificationReminder
    end

    it 'has the correct processor for low_balance_close_warning' do
      expect(
        Activity::Manager::PROCESSORS[:low_balance_close_warning]
      ).to eq Activity::Accounts::LowBalanceCloseWarning
    end

    it 'has the correct processor for negative_balance_triggered' do
      expect(
        Activity::Manager::PROCESSORS[:negative_balance_triggered]
      ).to eq Activity::Accounts::NegativeBalanceTriggered
    end

    it 'has the correct processor for new_comment' do
      expect(
        Activity::Manager::PROCESSORS[:new_comment]
      ).to eq Activity::Conversations::NewComment
    end

    it 'has the correct processor for new_admin_comment' do
      expect(
        Activity::Manager::PROCESSORS[:new_admin_comment]
      ).to eq Activity::Conversations::NewAdminComment
    end

    it 'has the correct processor for new_scheduled_transfer' do
      expect(
        Activity::Manager::PROCESSORS[:new_scheduled_transfer]
      ).to eq Activity::Transfers::Scheduled
    end

    it 'has the correct processor for new_transaction' do
      expect(
        Activity::Manager::PROCESSORS[:new_transaction]
      ).to eq Activity::Transactions::NewTransaction
    end

    it 'has the correct processor for partner_sendnote' do
      expect(
        Activity::Manager::PROCESSORS[:partner_sendnote]
      ).to eq Activity::Users::PartnerSendNote
    end

    it 'has the correct processor for taxes_plus_completed' do
      expect(
        Activity::Manager::PROCESSORS[:taxes_plus_completed]
      ).to eq Activity::TaxesPlus::Completed
    end

    it 'has the correct processor for taxes_plus_rejected' do
      expect(
        Activity::Manager::PROCESSORS[:taxes_plus_rejected]
      ).to eq Activity::TaxesPlus::Rejected
    end

    it 'has the correct processor for taxes_plus_billing_failed' do
      expect(
        Activity::Manager::PROCESSORS[:taxes_plus_billing_failed]
      ).to eq Activity::TaxesPlus::BillingFailed
    end

    it 'has the correct processor for transfer_errored' do
      expect(
        Activity::Manager::PROCESSORS[:transfer_errored]
      ).to eq Activity::Transfers::Errored
    end

    it 'has the correct processor for transfer_returned' do
      expect(
        Activity::Manager::PROCESSORS[:transfer_returned]
      ).to eq Activity::Transfers::Returned
    end

    it 'has the correct processor for use_card_reminder' do
      expect(
        Activity::Manager::PROCESSORS[:use_card_reminder]
      ).to eq Activity::Cards::UseCardReminder
    end

    it 'has the correct processor for vip_enabled' do
      expect(
        Activity::Manager::PROCESSORS[:vip_enabled]
      ).to eq Activity::Vip::Enabled
    end

    it 'has the correct processor for vip_disabled' do
      expect(
        Activity::Manager::PROCESSORS[:vip_disabled]
      ).to eq Activity::Vip::Disabled
    end
  end

  describe '#handle_async?' do
    it 'returns true if the async value is set in meta' do
      event.meta = { async: true }
      expect(subject.handle_async?).to eq true
    end

    it 'returns false if the async value is set in meta' do
      event.meta = { async: false }
      expect(subject.handle_async?).to eq false
    end

    it 'returns false if the async value is not set in meta' do
      expect(event.meta).to eq({})
      expect(subject.handle_async?).to eq false
    end
  end

  describe '#process' do
    it 'raises an error if there isnt a valid processor' do
      expect do
        described_class.new(activity_event: ActivityEvent.new(event: 'bogus'))
          .process
      end.to raise_error NotImplementedError
    end

    it 'calls #process_async on the processor if not async' do
      expect_any_instance_of(
        Activity::AccountApplications::Reminder
      ).to receive(:send).with(:process_async)
      described_class.new(
        activity_event:
          ActivityEvent.new(
            event: 'account_application_reminder',
            meta: {
              async: true
            }
          )
      ).process
    end

    it 'calls #process on the processor if not async' do
      expect_any_instance_of(
        Activity::AccountApplications::Reminder
      ).to receive(:send).with(:process)
      described_class.new(
        activity_event: ActivityEvent.new(event: 'account_application_reminder')
      ).process
    end

    it 'skips async processing if the event is async but we override it' do
      expect_any_instance_of(
        Activity::AccountApplications::Reminder
      ).to receive(:process)
      described_class
        .new(
          activity_event:
            ActivityEvent.new(
              event: 'account_application_reminder',
              meta: {
                async: true
              }
            )
        )
        .process(skip_async: true)
    end
  end
end
