module Transactions
  class Processor
    attr_reader :transactions, :account, :activity_events

    delegate :first_transaction_at,
             :cards_issued?,
             :issue_cards,
             :users,
             :first_debited_at,
             :mark_first_transaction,
             :api_client_trackings,
             to: :account

    def initialize(transactions:, account:)
      @transactions = ::Tran.where(id: transactions.map(&:id))
      @account = account
      @activity_events = []
    end

    def process
      Enricher.new(transactions: transactions, account: account).process
      update_account_timestamps
      trigger_webhooks
      handle_notifications
      transactions.where(processed_data_at: nil).update_all(
        processed_data_at: Time.now.utc
      )
    end

    def update_account_timestamps
      return unless transactions.present?

      account.update(
        last_transaction_posted_at:
          transactions.order(occurred_at: :desc).first.occurred_at
      )

      if first_transaction_at.nil? && transactions.count > 0
        mark_first_transaction(
          transaction: transactions.order(:occurred_at).first
        )
      end

      if account.initially_funded_at.nil? && transactions.credit.count > 0
        account.update(initially_funded_at: Time.now.utc)
        issue_cards unless cards_issued?
        users.map do |user|
          AnalyticsEvent.create(
            pfm_identity: user.reportable_identity,
            name: 'account-activated',
            data: {
              amount:
                '%.2f' % (transactions.credit.sum(:amount_in_cents).to_f / 100)
            },
            source: 'ruby',
            target: 'mixpanel'
          )
        end
      end

      if first_debited_at.nil? && transactions.debit.count > 0
        account.update(first_debited_at: Time.now.utc)
      end
    end

    def handle_notifications
      trans_to_notify =
        transactions.where(processed_notifications_at: nil).not_hold.to_a
      trans_to_notify.map do |t|
        t.update(processed_notifications_at: Time.now.utc)
      end
      users.map do |user|
        if user.push_new_charges
          trans_to_notify.map do |t|
            @activity_events <<
              ActivityEvent.create(
                event: Activity::Transactions::NewTransaction::EVENT,
                user: user,
                meta: { id: t.id, async: true }
              )
          end
        end
      end
    end

    def trigger_webhooks
      api_client_trackings.active.pluck(:api_client_id).map do |api_client_id|
        WebhookMessage.create(
          message: WebhookMessage::TRANSACTION_UPDATE_MESSAGE,
          data: { id: id },
          api_client_id: api_client_id
        )
      end
    end
  end
end
