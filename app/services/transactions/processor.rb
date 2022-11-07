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
             :cards,
             to: :account

    def initialize(transactions:, account:)
      @transactions = ::Tran.where(id: transactions.map(&:id))
      @account = account
      @activity_events = []
    end

    # When changing, please update https://docs.google.com/drawings/d/1rvlVQ8Ciaxckg3doyWbp7MKRa6Vs7UNq-05JGekl_3s/edit
    def process
      Enricher.new(transactions: transactions, account: account).process

      update_virtual_card_limit_restrictions
      update_account_timestamps
      trigger_webhooks
      handle_notifications
      update_app_access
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

      transactions
        .where.not(card_id: nil)
        .map do |tx|
          if tx.card.last_transaction_at.nil? ||
               tx.card.last_transaction_at < tx.occurred_at
            tx.card.update(last_transaction_at: tx.occurred_at)
          end
        end

      if first_transaction_at.nil? && transactions.count > 0
        mark_first_transaction(
          transaction: transactions.order(:occurred_at).first
        )
      end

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

    def handle_notifications
      RedisMutex.with_lock(account) do
        unprocessed_txs = transactions.unprocessed.where(archived_at: nil)
        new_deposit_txs = unprocessed_txs.for_deposit_transfers
        new_withdrawal_txs = unprocessed_txs.for_withdrawal_transfers
        wire_txs = unprocessed_txs.from_wire
        other_new_txs =
          unprocessed_txs
            .where.not(id: new_deposit_txs.pluck(:id))
            .where.not(id: new_withdrawal_txs.pluck(:id))
            .where('original_name NOT ILIKE ?', Tran::DEPOSIT_HEURISTIC)

        # need to update transfer clearance before the notification
        if new_deposit_txs.present?
          new_deposit_txs.map do |tx|
            unless tx.transfer.cleared_at
              tx.transfer.update(cleared_at: Time.current)
            end
          end
        end

        if new_withdrawal_txs.present?
          new_withdrawal_txs.map do |tx|
            unless tx.transfer.cleared_at
              tx.transfer.update(cleared_at: Time.current)
            end
          end
        end

        users.map do |user|
          wire_txs.each do |tx|
            Mailers::WireMailerJob.perform_later(
              transfer_id: tx.transfer_id,
              event: :wire_processed
            )
          end
          if account.team.push_updates_to?(user: user, type: :push_new_charges)
            @activity_events +=
              ActivityEvent.create(
                other_new_txs.map do |t|
                  {
                    event:
                      if t.is_zeta_interest?
                        Activity::Transactions::InterestPayout::EVENT
                      else
                        Activity::Transactions::NewTransaction::EVENT
                      end,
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

    def update_app_access
      if transactions.present? &&
           account.product_test_participant?(
             test_name: ProductTests::Name::FUNDING_FLOW_V6,
             variant: 'test_a'
           )
        account.users.each do |u|
          unless u.seen_ftes.include?('funding')
            u.update(seen_ftes: u.seen_ftes + ['funding'])
          end
        end
      end
    end

    # should 'instant' update for direct deposits,
    # external ach pushed in, card funding (Cashapp)
    # should delay 12 hours for Zeta as ODFI transfers
    def update_virtual_card_limit_restrictions
      return if account.initially_funded_at?
      return unless transactions.credit.present?

      wait_until =
        if transactions.credit.not_microdeposit.where(transfer_id: nil).exists?
          12.hours.from_now
        else
          1.minute.from_now
        end
      Limits::UpdateVirtualCardLimitJob
        .set(wait_until: wait_until)
        .perform_later(account_id: account.id)
    end
  end
end
