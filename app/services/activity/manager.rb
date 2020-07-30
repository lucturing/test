module Activity
  class Manager < Base
    PROCESSORS = {
      account_created_as_primary: Activity::Accounts::AccountCreatedAsPrimary,
      account_created_as_partner: Activity::Accounts::AccountCreatedAsPartner,
      account_denied_as_primary: Activity::Accounts::AccountDeniedAsPrimary,
      account_denied_as_partner: Activity::Accounts::AccountDeniedAsPartner,
      account_not_yet_funded: Activity::Accounts::AccountNotYetFunded,
      add_anniversary: Activity::Users::AddAnniversary,
      anniversary: Activity::Users::Anniversary,
      balance_update: Activity::Accounts::BalanceUpdate,
      birthday: Activity::Users::Birthday,
      card_activated: Activity::Cards::Activated,
      card_awaiting_activation: Activity::Cards::RemindToActivate,
      card_damaged: Activity::Cards::Damaged,
      card_frozen: Activity::Cards::Frozen,
      card_lost: Activity::Cards::Lost,
      card_unfrozen: Activity::Cards::Unfrozen,
      card_stolen: Activity::Cards::Stolen,
      counterparty_unlinked: Activity::Counterparties::Unlinked,
      first_account_transaction:
        Activity::Transactions::FirstAccountTransaction,
      goal_target_reached: Activity::Goals::TargetReached,
      low_balance_update: Activity::Accounts::LowBalanceUpdate,
      low_bill_reserve_update: Activity::Accounts::LowBillReserveUpdate,
      negative_balance_triggered: Activity::Accounts::NegativeBalanceTriggered,
      new_comment: Activity::Conversations::NewComment,
      new_transaction: Activity::Transactions::NewTransaction,
      partner_claimed: Activity::Users::PartnerClaimed,
      use_card_reminder: Activity::Cards::UseCardReminder,
      user_created: Activity::Users::Created
    }

    def handle_async?
      meta.with_indifferent_access['async'].to_s == 'true'
    end

    def process(skip_async: false)
      unless PROCESSORS[event.to_sym].present?
        raise NotImplementedError.new("Handler not implemented for #{event}")
      end

      PROCESSORS[event.to_sym].new(activity_event: activity_event).send(
        handle_async? && !skip_async ? :process_async : :process
      )
    end
  end
end
