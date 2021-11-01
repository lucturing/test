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

    # When changing, please update https://docs.google.com/drawings/d/1rvlVQ8Ciaxckg3doyWbp7MKRa6Vs7UNq-05JGekl_3s/edit
    def process
      Enricher.new(transactions: transactions.not_hold, account: account)
        .process

      # handle card event matchup
      # figure out pending to posted conversion
      update_account_timestamps
      trigger_webhooks
      handle_notifications
      transactions
        .where(processed_data_at: nil)
        .update_all(processed_data_at: Time.now.utc)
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

      handle_fbo_migration_funding_transfer

      if account.initially_funded_at.nil? &&
           transactions.not_microdeposit.count > 0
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

    def handle_fbo_migration_funding_transfer
      return if account.funding_transfer_completed?
      return unless account.migrated_from.present?

      transactions.credit.each do |tx|
        next unless tx.original_name.match? Tran::FBO_DEPOSIT_HEURISTIC
        break if account.reload.funding_transfer_completed?
        FboMigration::SubaccountReplenishmentJob.perform_later(
          tx_id: tx.id,
          retriable: true
        )
      end
    end

    def handle_notifications
      RedisMutex.with_lock(account) do
        unprocessed_txs = transactions.unprocessed.not_hold
        new_deposit_txs = unprocessed_txs.for_deposit_transfers
        new_withdrawal_txs = unprocessed_txs.for_withdrawal_transfers
        wire_txs = unprocessed_txs.from_wire
        other_new_txs =
          unprocessed_txs
            .where.not(id: new_deposit_txs.pluck(:id))
            .where.not(id: new_withdrawal_txs.pluck(:id))
            .where('original_name NOT ILIKE ?', Tran::DEPOSIT_HEURISTIC)

        users.map do |user|
          wire_txs.each do |tx|
            Mailers::WireMailerJob.perform_later(
              transfer_id: tx.transfer_id,
              event: :wire_processed
            )
          end
          if user.push_new_charges
            @activity_events +=
              ActivityEvent.create(
                other_new_txs.map do |t|
                  {
                    event: Activity::Transactions::NewTransaction::EVENT,
                    user: user,
                    meta: {
                      id: t.id,
                      account_id: account.id,
                      async: true
                    }
                  }
                end
              )

            @activity_events +=
              Transactions::TransferNotifier.new(
                transactions: new_deposit_txs,
                user: user
              ).send_notifications

            @activity_events +=
              Transactions::TransferNotifier.new(
                transactions: new_withdrawal_txs,
                user: user
              ).send_notifications
          end
        end

        new_deposit_txs.update_all(processed_notifications_at: Time.current)
        new_withdrawal_txs.update_all(processed_notifications_at: Time.current)
        other_new_txs.update_all(processed_notifications_at: Time.current)
      end
    rescue RedisMutex::LockError => e
      Rails.logger.error(
        "Attempted to handle notifications for Account (#{
          account.id
        }), but could not obtain a lock within 1 second"
      )
    end

    def trigger_webhooks
      api_client_trackings
        .active
        .pluck(:api_client_id)
        .map do |api_client_id|
          WebhookMessage.create(
            message: WebhookMessage::TRANSACTION_UPDATE_MESSAGE,
            data: {
              id: id
            },
            api_client_id: api_client_id
          )
        end
    end
  end
end
