module Transactions
  class Processor
    attr_reader :transactions, :account, :activity_events

    def initialize(transactions:, account:)
      @transactions = ::Tran.where(id: transactions.map(&:id))
      @account = account
      @activity_events = []
    end

    def process
      update_account_timestamps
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

      if account.first_transaction_at.nil? && transactions.count > 0
        account.mark_first_transaction(
          transaction: transactions.order(:occurred_at).first
        )
      end

      if account.initially_funded_at.nil? && transactions.credit.count > 0
        account.update(initially_funded_at: Time.now.utc)
        account.issue_cards unless account.cards_issued?
        account.users.map do |user|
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

      if account.first_debited_at.nil? && transactions.debit.count > 0
        account.update(first_debited_at: Time.now.utc)
      end
    end

    def handle_notifications
      account.users.map do |user|
        if user.push_new_charges
          transactions.where(processed_notifications_at: nil).not_hold
            .map do |t|
            @activity_events <<
              ActivityEvent.create(
                event: Activity::Transactions::NewTransaction::EVENT,
                user: user,
                meta: { id: t.id }
              )

            if t.transfer_id
              ActivityEvent.create(
                event: Activity::Transactions::PostedAch::EVENT,
                user: user,
                meta: { id: t.id }
              )
            end
          end
        end
      end
      transactions.where(processed_notifications_at: nil).update_all(
        processed_notifications_at: Time.now.utc
      )
    end
  end
end
