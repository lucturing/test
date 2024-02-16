module Transfers
  module Handlers
    class Ach < CounterpartyBase
      include Transfers::ProcessingHelpers::Counterparty

      def process
        validate_transfer
        validate_counterparty_blacklist
        validate_counterparty_balance
        validate_counterparty
        validate_high_risk_counterparty

        if counterparty.plaid?
          # trigger an ID update async
          Counterparties::IdentityUpdaterJob.perform_later(id: counterparty.id)
        end

        transfer.update(status: 'submitting')
        @response =
          transfer.vault_client.ach_api.create(
            params: create_params,
            idempotency_key: transfer.idempotency_key
          )
        handle_response(@response)

        ht = HiddenTemple::Ach.new(transfer: transfer)
        if ht.online?
          ht.create
          transfer.update(status: 'sent')
        end

        dd_pt_2_notify_if_needed
        dd_pt_3_notify_if_needed

        transfer
      end

      def dd_pt_2_notify_if_needed
        return unless transfer.from_type == 'Counterparty'
        return if transfer.account.had_a_direct_deposit?
        if transfer.account.notification_meta[
             'direct_deposit_reminder_journey_pt2'
           ].present?
          return
        end
        if Transfer.where(
             account_id: transfer.account_id,
             from_type: 'Counterparty',
             recurring_transfer_id: nil,
             status: 'sent'
           ).count == 4
          transfer.account.notification_meta[
            'direct_deposit_reminder_journey_pt2'
          ] =
            Time.current

          transfer.account.save

          transfer
            .account
            .owners
            .each do |user|
              Mailchimp::Journeys.new(
                user: user,
                journey_name: 'direct_deposit_reminder_journey_pt2'
              ).process
            end
        end
      end

      def dd_pt_3_notify_if_needed
        return unless transfer.from_type == 'Counterparty'
        return if transfer.account.had_a_direct_deposit?
        if transfer.account.notification_meta[
             'direct_deposit_reminder_journey_pt3'
           ].present?
          return
        end

        if Transfer
             .where(
               account_id: transfer.account_id,
               from_type: 'Counterparty',
               status: 'sent'
             )
             .where.not(recurring_transfer_id: nil)
             .count == 2
          transfer.account.notification_meta[
            'direct_deposit_reminder_journey_pt3'
          ] =
            Time.current

          transfer.account.save

          transfer
            .account
            .owners
            .each do |user|
              Mailchimp::Journeys.new(
                user: user,
                journey_name: 'direct_deposit_reminder_journey_pt3'
              ).process
            end
        end
      end

      def handle_response(response)
        if response.success? && response.data.id
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            scheduled_settlement: response.data.scheduled_settlement,
            effective_date: response.data.effective_date,
            processed_at: Time.current
          )
          handle_post
        else
          if response.status == 202
            Canary::Escalations::Sre.notify(
              'Transfer received duplicate idempotency in processing. Please reconcile.',
              { transfer_id: transfer.id }
            )
          elsif response.status == 429
            # we're getting rate limited
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          elsif response.status == 500
            if response.data&.error&.downcase&.include?('internal error')
              # in this case, TP is having troubles keeping up with load. retry
              # until it completes.
              ErrorLog.create(
                location: 'Transfers::Handlers::Ach#handle_response',
                message: 'ACH could not be submitted - retrying',
                data: response,
                source: transfer
              )
              raise Transfers::WillRetryProcessingError.new('enqueue for retry')
            else
              ErrorLog.create(
                location: 'Transfers::Handlers::Ach#handle_response',
                message: 'ACH could not be submitted',
                data: response,
                source: transfer
              )
              raise Transfers::ProcessingError.new(
                      "ACH could not be submitted - #{response.to_h}"
                    )
            end
          elsif response.status == 400 &&
                response.data&.error&.match?(
                  /amount must not exceed.+available balance/
                )
            cancel!(msg: 'insufficient funds', nsf: true)
            raise(
              Transfers::ProcessingError,
              "Cannot send Transfer #{transfer.id}; due to insufficient funds"
            )
          elsif response.status == 400 &&
                (
                  response.data&.error&.downcase&.include?(
                    'ach matches the counterparty'
                  ) ||
                    response.data&.error&.downcase&.include?(
                      'originating account identical to counterparty'
                    )
                )
            cancel!(msg: "Transfers can't be from and to the same account")
            raise Transfers::ProcessingError.new('ACH could not be submitted')
          else
            ErrorLog.create(
              location: 'Transfers::Handlers::Ach#handle_response',
              message: 'ACH could not be submitted - will retry',
              data: response,
              source: transfer
            )

            # re-enqueue b/c of a potential timeout
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          end
        end
      end

      def create_params
        {
          account_id: account.tp_id,
          amount: amount_in_dollars,
          counterparty_id: counterparty_token,
          direction: transfer.direction,
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service:
            if service == Transfer::ON_DEMAND_SERVICE
              Transfer::SAMEDAY_SERVICE
            else
              service
            end,
          userdata:
            if ENV['SERVER_ENV'] == 'production'
              nil
            else
              { manual: true, scheduled_settlement: 0 }
            end
        }.compact
      end

      def validate_counterparty_blacklist
        if counterparty.blacklisted?
          cancel!(
            msg: 'There was a problem with your linked account',
            cancelation_code: Transfer::COUNTERPARTY_BLACKLISTED_CODE
          )
          raise Transfers::ProcessingError.new('Counterparty Blacklisted')
        end
      end

      private

      def handle_post
        if transfer.is_account_funding_transfer &&
             transfer.from.is_a?(Counterparty)
          ActivityEvent.create(
            event: Activity::Transfers::FundingAchProcessed::EVENT,
            user: transfer.creator,
            meta: {
              id: transfer.id,
              async: true
            }
          )
        end
      end
    end
  end
end
