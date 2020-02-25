module Transactions
  class Sync
    attr_reader :account, :user, :partner, :activity_events
    attr_accessor :transactions # accessor for ease of testing

    def initialize(account:)
      @account = account
      @user = account.user
      @partner = user.partner
      @transactions = []
      @activity_events = []
    end

    def process(from:, to: Time.now.utc)
      api_client.get(from: from, to: to).map do |t_data|
        @transactions << Transactions::Upserter.new(account: account, data: t_data).process
      end

      update_account_timestamps
      notify_users
    end

    def update_account_timestamps
      return unless transactions.present?

      sorted = transactions.sort_by(&:occurred_at)
      account.cards.active.last.update(last_transaction_at: sorted.last.occurred_at)

      if account.first_card_transaction_at.nil?
        account.mark_first_transaction(transaction: sorted.first)
      end
    end

    def notify_users
      if user.push_new_charges
        transactions.map do |t|
          @activity_events << ActivityEvent.create(
            event: 'new_transaction',
            user: user,
            meta: {
              transaction_id: t.id,
              owner: 'me'
            }
          )
        end
      end
      if partner&.push_new_charges
        transactions.map do |t|
          @activity_events << ActivityEvent.create(
            event: 'new_transaction',
            user: partner,
            meta: {
              transaction_id: t.id,
              owner: 'partner'
            }
          )
        end
      end
    end

    def api_client
      @api_client ||= Galileo::Transactions.new(account: account)
    end
  end
end