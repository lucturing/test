module Transactions
  class Processor
    attr_reader :transactions, :account, :activity_events

    delegate :first_transaction_at,
             :cards_issued?,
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
      Enricher.new(transactions:, account:).process

      update_account_timestamps
      trigger_webhooks
      handle_notifications
      account.update_virtual_card_initial_limits

      transactions
        .where(processed_data_at: nil)
        .update_all(processed_data_at: Time.current,
                    updated_at: Time.current)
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
          timestamp = tx.bank_timestamp.presence || tx.occurred_at
          if tx.card.last_transaction_at.nil? ||
             tx.card.last_transaction_at < timestamp
            tx.card.update(last_transaction_at: timestamp)
          end
        end

      if first_transaction_at.nil? && transactions.not_microdeposit.count > 0
        mark_first_transaction(
          transaction: transactions.order(:occurred_at).first
        )
      end

      if account.initially_funded_at.nil? &&
         transactions.not_microdeposit.count > 0
        account.update(initially_funded_at: Time.current)
        account.handle_after_funding
        users.map do |user|
          AnalyticsEvent.create(
            user:,
            name: 'account-activated',
            data: {
              amount:
                format('%.2f',
                       (transactions.credit.sum(:amount_in_cents).to_f / 100))
            },
            source: 'ruby',
            target: 'mixpanel'
          )
        end
      end

      return unless first_debited_at.nil? && transactions.debit.count > 0

      account.update(first_debited_at: Time.current)
      Conversations::OnboardingConversationCreator.new(
        source: transactions.debit.order(:occurred_at).first,
        team: account.team,
        subject: 'Welcome to your first transaction!',
        body: <<~BODY.squish
          Spotted something interesting? 💸 Tag anyone on the
          account by @ them to share your thoughts, questions,
          or high-fives right here on this transaction.
        BODY
      ).process
    end

    def handle_notifications
      RedisMutex.with_lock(account) do
        unprocessed_txs = transactions.unprocessed.where(archived_at: nil)
        new_deposit_txs = unprocessed_txs.for_deposit_transfers
        new_withdrawal_txs = unprocessed_txs.for_withdrawal_transfers
        new_incoming_zeta_pay_txs =
          unprocessed_txs.for_incoming_zeta_pay_transfers
        wire_txs = unprocessed_txs.from_wire
        other_new_txs =
          unprocessed_txs
          .where.not(id: new_deposit_txs.pluck(:id))
          .where.not(id: new_withdrawal_txs.pluck(:id))
          .where.not(id: new_incoming_zeta_pay_txs.pluck(:id))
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

        if new_incoming_zeta_pay_txs.present?
          new_incoming_zeta_pay_txs.map do |tx|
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

          @activity_events +=
            ActivityEvent.create(
              other_new_txs
                .filter do |tx|
                  # Avoid creating activity events for new transactions for teams
                  # that have opted out of push notifications. If `NewTransaction`
                  # activity is updated to send an Alert or other comms, this filter
                  # should be removed
                  tx.is_zeta_interest? ||
                    tx.team.push_updates_to?(
                      user:,
                      type: :push_new_charges
                    )
                end
                .map do |t|
                  {
                    event:
                      if t.is_zeta_interest?
                        Activity::Transactions::InterestPayout::EVENT
                      else
                        Activity::Transactions::NewTransaction::EVENT
                      end,
                    user:,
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
              transactions: new_incoming_zeta_pay_txs,
              user:
            ).send_notifications

          @activity_events +=
            Transactions::TransferNotifier.new(
              transactions: new_deposit_txs,
              user:
            ).send_notifications

          @activity_events +=
            Transactions::TransferNotifier.new(
              transactions: new_withdrawal_txs,
              user:
            ).send_notifications
        end

        new_deposit_txs.update_all(processed_notifications_at: Time.current,
                                   updated_at: Time.current)
        new_withdrawal_txs.update_all(processed_notifications_at: Time.current,
                                      updated_at: Time.current)
        new_incoming_zeta_pay_txs.update_all(
          processed_notifications_at: Time.current,
          updated_at: Time.current
        )
        other_new_txs.update_all(processed_notifications_at: Time.current,
                                 updated_at: Time.current)
      end
    rescue RedisMutex::LockError => e
      Rails.logger.error(
        "Attempted to handle notifications for Account (#{
          account.id
        }), but could not obtain a lock within 1 second"
      )
    end

    def trigger_webhooks
      # TODO: Revisit this when/if we need to send
      # transaction updates to API clients. Consider
      # moving this to a background job or separate service
      # api_client_trackings
      #   .active
      #   .pluck(:api_client_id)
      #   .map do |api_client_id|
      #     WebhookMessage.create(
      #       message: WebhookMessage::TRANSACTION_UPDATE_MESSAGE,
      #       data: {
      #         id: id
      #       },
      #       api_client_id: api_client_id
      #     )
      #   end
    end
  end
end
