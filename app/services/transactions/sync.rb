module Transactions
  class Sync
    attr_reader :account, :activity_events
    attr_accessor :transactions # accessor for ease of testing

    def initialize(account:)
      @account = account
      @transactions = []
      @activity_events = []
    end

    def process(from:, to: Time.now.utc)
      api_client.fetch(from: from, to: to).map do |t_data|
        @transactions <<
          Transactions::Upserter.new(account: account, data: t_data).process
      end

      update_account_timestamps
      notify_users
    end

    def update_account_timestamps
      return unless transactions.present?

      sorted = transactions.sort_by(&:occurred_at)
      # @todo - we dont know which card transactions were for.
      # account.cards&.active&.last&.update(
      #   last_transaction_at: sorted.last.occurred_at
      # )

      if account.first_transaction_at.nil? && sorted.count > 0
        account.mark_first_transaction(transaction: sorted.first)
      end

      if account.first_debited_at.nil? && sorted.select(&:debit?).count > 0
        account.update(first_debited_at: Time.now.utc)
      end
    end

    def notify_users
      account.users.map do |user|
        if user.push_new_charges
          transactions.map do |t|
            @activity_events <<
              ActivityEvent.create(
                event: 'new_transaction',
                user: user,
                meta: { id: t.id, owner: 'me' } # @todo find who the owner of the transaction is
              )
          end
        end
      end
    end

    def api_client
      @api_client ||= Accounts::Transactions.new(account: account)
    end
  end
end
