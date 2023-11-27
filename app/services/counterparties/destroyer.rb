module Counterparties
  class Destroyer
    attr_reader :counterparty, :user

    def initialize(counterparty:, user:)
      @counterparty = counterparty
      @user = user
    end

    def process
      cancel_pending_transfers
      cancel_recurring_transfers
      delete_in_plaid if counterparty.plaid_access_token.present?
      counterparty.update(deleted_at: Time.current, deleted_by_id: user.id)
      true
    end

    private

    def delete_in_plaid
      begin
        ::PlaidApi::Auth
          .new(keyset: counterparty.plaid_client)
          .delete(access_token: counterparty.plaid_access_token)
        counterparty.update(
          plaid_access_token: nil,
          linked: false,
          plaid_public_token: nil
        )
      rescue PlaidApi::Error => e
        true
      end
    end

    def cancel_pending_transfers
      Transfer
        .where(from: counterparty)
        .or(Transfer.where(to: counterparty))
        .unprocessed
        .map { |xfer| xfer.cancel!(by_user: user) }
    end

    def cancel_recurring_transfers
      RecurringTransfer
        .where(from: counterparty)
        .or(RecurringTransfer.where(to: counterparty))
        .active
        .map do |rt|
          RecurringTransfers::Destroyer.new(recurring_transfer: rt, user: user)
            .process
        end
    end
  end
end
