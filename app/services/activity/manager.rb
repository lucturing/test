module Activity
  class Manager < Base
    PROCESSORS = {
      account_approved: Activity::Accounts::Approved,
      account_denied: Activity::Accounts::Denied,
      account_application_reminder: Activity::AccountApplications::Reminder,
      manual_review_documentation_needed:
        Activity::AccountApplications::ManualReview::DocumentationNeeded,
      account_card_on_its_way: Activity::Accounts::CardOnItsWay,
      account_not_yet_funded: Activity::Accounts::AccountNotYetFunded,
      add_anniversary: Activity::Users::AddAnniversary,
      additional_owner_approved: Activity::AdditionalOwners::Approved,
      additional_owner_denied: Activity::AdditionalOwners::Denied,
      additional_owner_invitation_created:
        Activity::AdditionalOwners::InvitationCreated,
      additional_owner_existing_user_invited:
        Activity::AdditionalOwners::ExistingUserInvited,
      additional_owner_invitee_declined:
        Activity::AdditionalOwners::InviteeDeclined,
      additional_owner_application_denied_owner_notifier:
        Activity::AdditionalOwners::ApplicationDeniedOwnerNotifier,
      additional_owner_manual_review_owner_notifier:
        Activity::AdditionalOwners::ManualReviewOwnerNotifier,
      additional_owner_application_invite_archived_due_to_fraud:
        Activity::AdditionalOwners::InviteArchivedDueToFraud,
      anniversary: Activity::Users::Anniversary,
      astra_review_approved: Activity::Astra::ReviewApproved,
      astra_review_rejected: Activity::Astra::ReviewRejected,
      automation_rule_created: Activity::AutomationPlus::AutomationRuleCreated,
      automation_delayed: Activity::AutomationPlus::AutomationDelayed,
      automation_expired: Activity::AutomationPlus::AutomationExpired,
      automation_failed: Activity::AutomationPlus::AutomationFailed,
      automation_reminder: Activity::AutomationPlus::AutomationReminder,
      automation_succeeded: Activity::AutomationPlus::AutomationSucceeded,
      balance_update: Activity::Accounts::BalanceUpdate,
      bank_holiday: Activity::Holidays::BankHoliday,
      bill_reserve_changed: Activity::Accounts::BillReserveChanged,
      bill_skipped: Activity::Bills::Skipped,
      bill_stopped: Activity::Bills::Stopped,
      bill_underfunded: Activity::Bills::Underfunded,
      birthday: Activity::Users::Birthday,
      book_transfer_processed: Activity::Transfers::BookProcessed,
      card_activated: Activity::Cards::Activated,
      card_damaged: Activity::Cards::Damaged,
      card_declined: Activity::CardEvents::Decline,
      card_tokenization_failed: Activity::CardEvents::TokenizationFailed,
      card_frozen: Activity::Cards::Frozen,
      card_lost: Activity::Cards::Lost,
      card_single_use: Activity::Cards::SingleUse,
      card_unfrozen: Activity::Cards::Unfrozen,
      card_stolen: Activity::Cards::Stolen,
      card_attrition: Activity::Cards::Attrition,
      card_tokenized: Activity::Cards::Tokenized,
      check_deposit_error: Activity::CheckDeposits::DepositError,
      check_deposit_returned: Activity::CheckDeposits::ReturnedError,
      check_deposit_returned_error: Activity::CheckDeposits::ReturnedError,
      check_deposit_submitted: Activity::CheckDeposits::Submitted,
      check_payment_cashed: Activity::PaySomeone::CheckIssue::Cleared,
      check_payment_dishonored: Activity::PaySomeone::CheckIssue::Dishonored,
      check_payment_expired: Activity::PaySomeone::CheckIssue::Expired,
      companion_added: Activity::Companions::Added,
      companion_card_issued: Activity::Companions::CardIssued,
      companion_manual_review_documentation_needed: Activity::AccountApplications::ManualReview::CompanionDocumentationNeeded,
      conflicting_card_rule: Activity::Transactions::ConflictingCardRule,
      counterparty_unlinked: Activity::Counterparties::Unlinked,
      create_first_goal_reminder: Activity::Goals::CreateFirstGoal,
      deposit_posted: Activity::Transfers::DepositPosted,
      direct_deposit_reminder: Activity::Accounts::DirectDeposit::Reminder,
      external_account_no_data: Activity::ExternalAccounts::NoData,
      external_account_unlinked: Activity::ExternalAccounts::Unlinked,
      first_ach_deposit_funds_available:
        Activity::Transfers::FirstDepositFundsAvailable,
      first_ach_deposit_posted: Activity::Transfers::FirstDepositPosted,
      first_ach_deposit_processed: Activity::Transfers::FirstDepositProcessed,
      funding_transfer_canceled: Activity::Accounts::FundingTransferCanceled,
      funding_ach_processed: Activity::Transfers::FundingAchProcessed,
      goal_recurring_transfer_created:
        Activity::Goals::RecurringTransferCreated,
      goal_milestone_reached: Activity::Goals::MilestoneReached,
      goal_target_reached: Activity::Goals::TargetReached,
      goal_target_date_and_or_target_amount_updated:
        Activity::Goals::GoalUpdated,
      holiday_new_years_day: Activity::Holidays::NewYearsDay,
      holiday_valentines_day: Activity::Holidays::ValentinesDay,
      holiday_fund_reminder: Activity::Holidays::FundReminder,
      incoming_ach_data_failed: Activity::IncomingAchData::Failed,
      interest_payout: Activity::Transactions::InterestPayout,
      link_micro_deposits: Activity::Counterparties::VerificationReminder,
      user_login_failed: Activity::Users::LoginFailed,
      low_balance_close_warning: Activity::Accounts::LowBalanceCloseWarning,
      negative_balance_triggered: Activity::Accounts::NegativeBalanceTriggered,
      new_comment: Activity::Conversations::NewComment,
      new_admin_comment: Activity::Conversations::NewAdminComment,
      new_scheduled_transfer: Activity::Transfers::Scheduled,
      new_transaction: Activity::Transactions::NewTransaction,
      partner_deposit_error: Activity::CheckDeposits::PartnerDepositError,
      partner_deposit_returned: Activity::CheckDeposits::PartnerDepositReturned,
      partner_sendnote: Activity::Users::PartnerSendNote,
      partner_payment_sent: Activity::PaySomeone::PartnerSent,
      partner_transfer_errored: Activity::Transfers::PartnerErrored,
      partner_transfer_returned: Activity::Transfers::PartnerReturned,
      payment_errored: Activity::PaySomeone::Error,
      payment_sent: Activity::PaySomeone::Sent,
      payment_returned: Activity::PaySomeone::Returned,
      pmf_survey_triggered: Activity::Users::PmfSurveyTriggered,
      referral_converted: Activity::Referrals::ReferralConverted,
      referral_referred_converted_full:
        Activity::Referrals::ReferredConvertedFull,
      referral_referrer_converted_full:
        Activity::Referrals::ReferrerConvertedFull,
      referred_reminder: Activity::Referrals::ReferredReminder,
      set_bill_reserve_reminder: Activity::Accounts::SetBillReserveReminder,
      tax_doc_available: Activity::Users::TaxDocAvailable,
      taxes_plus_completed: Activity::TaxesPlus::Completed,
      taxes_plus_rejected: Activity::TaxesPlus::Rejected,
      taxes_plus_billing_failed: Activity::TaxesPlus::BillingFailed,
      transfer_canceled_nsf: Activity::Transfers::CanceledNsf,
      transfer_canceled: Activity::Transfers::Canceled,
      transfer_errored: Activity::Transfers::Errored,
      transfer_returned: Activity::Transfers::Returned,
      upgrade_app: Activity::Users::UpgradeApp,
      use_card_reminder: Activity::Cards::UseCardReminder,
      user_account_locked: Activity::Users::AccountLocked,
      user_account_unlocked: Activity::Users::AccountUnlocked,
      waitlist_enrolled: Activity::Waitlists::Enrolled,
      withdrawal_posted: Activity::Transfers::WithdrawalPosted,
      vip_enabled: Activity::Vip::Enabled,
      vip_disabled: Activity::Vip::Disabled,
      zeta_pay_received: Activity::ZetaPay::Received,
      zeta_plus_enabled: Activity::ZetaPlus::Enabled
    }

    def handle_async?
      meta.with_indifferent_access['async'].to_s == 'true'
    end

    def process(skip_async: false)
      unless PROCESSORS[event.to_sym].present?
        raise NotImplementedError,
              "Handler not implemented for #{event}"
      end

      PROCESSORS[event.to_sym]
        .new(activity_event:)
        .send(handle_async? && !skip_async ? :process_async : :process)
    end
  end
end
