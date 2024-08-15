module Transfers
  class Filtered
    attr_reader :user, :filter, :account

    delegate :user_ids, to: :account

    def initialize(user:, filter:, account:)
      @user = user
      @filter = filter
      @account = account
    end

    def transfers
      return Transfer.none unless user

      if filter == 'current_and_future'
        unprocessed_future_xfers
      elsif filter == 'history'
        completed_transfers
      elsif filter == 'pending'
        pending_transfers
      else
        Transfer.none
      end
    end

    def unprocessed_future_xfers
      non_automation_transfers
        .where(
          account:,
          creator_id: user_ids,
          status: %w[hold pending processing],
          processed_at: nil
        )
        .where.not(limit_type: LimitRestriction::ZETA_PAY_KEY)
        .where.not(provider: Transfer::ASTRA_KEY)
        .or(
          # exclude astra transfers where the transaction has appeared,
          # but the transfer has not been sent on TP's side yet
          non_automation_transfers.where(
            creator_id: user_ids,
            account:,
            status: %w[hold pending],
            transaction_appeared_at: nil,
            processed_at: nil,
            provider: Transfer::ASTRA_KEY
          )
        )
    end

    def completed_transfers
      non_automation_transfers
        .where(
          account:,
          creator_id: user_ids,
          status: Transfer::FAILED_STATUSES
        )
        .or(
          non_automation_transfers
            .where(
              creator_id: user_ids,
              account:,
              status: %w[pending sent cleared]
            )
            .where.not(transaction_appeared_at: nil)
        )
        .or(
          non_automation_transfers.where(
            creator_id: user_ids,
            account:,
            limit_type: LimitRestriction::ZETA_PAY_KEY
          )
        )
        .or(
          # include astra transfers where the transaction has appeared,
          # but the transfer has not been sent on TP's side yet
          non_automation_transfers.where(
            creator_id: user_ids,
            account:,
            provider: Transfer::ASTRA_KEY,
            status: [Transfer::SENT_STATUS, Transfer::PENDING_STATUS]
          )
          .where.not(processed_at: nil)
        )
        .or(
          # include errored-out astra transfers
          non_automation_transfers.where(
            creator_id: user_ids,
            account:,
            provider: Transfer::ASTRA_KEY,
            status: Transfer::FAILED_STATUSES
          )
        )
    end

    def pending_transfers
      non_automation_transfers
        .where(
          creator_id: user_ids,
          account:,
          status: %w[sent pending],
          transaction_appeared_at: nil
        )
        .or(
          # Astra transfers that are submitting
          non_automation_transfers.where(
            creator_id: user_ids,
            account:,
            provider: Transfer::ASTRA_KEY,
            status: Transfer::SUBMITTING_STATUS
          )
        )
        .where.not(processed_at: nil)
        .where.not(limit_type: LimitRestriction::ZETA_PAY_KEY)
    end

    private

    def non_automation_transfers
      ::Transfer
        .where.not(from_type: InternalAccount.name)
        .where.not(to_type: InternalAccount.name)
        .where(recurring_transfer_id: nil)
        .or(
          ::Transfer
          .where.not(from_type: InternalAccount.name)
          .where.not(to_type: InternalAccount.name)
          .where.not(
            recurring_transfer_id:
              account
                .automations
                .active
                .not_deleted
                .where(source_type: RecurringTransfer.name)
                .pluck(:source_id)
          )
        )
    end
  end
end
