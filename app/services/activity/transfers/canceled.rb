module Activity
  module Transfers
    class Canceled < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_canceled'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        unless transfer&.creator_id == user.id &&
                 transfer&.involved_account.present?
          return
        end

        transfer
          .involved_account
          .users
          .where.not(id: user.id)
          .each do |partner|
            ActivityEvent.create(
              user: partner,
              event: Activity::Transfers::PartnerErrored::EVENT,
              meta: meta
            )
          end

        title =
          if transfer.cancelation_code == Transfer::PLAID_AUTO_VERIF_FAILED_CODE
            '⚠️ Alert: Transfer Delayed'
          elsif transfer.cancelation_code ==
                Transfer::PLAID_MANUAL_VERIF_FAILED_CODE
            '⚠️ Alert: Verification needed'
          elsif transfer.cancelation_code == Transfer::NSF_FAILED_CODE
            '⚠️ Alert: Your transfer was canceled'
          else
            '⚠️ Alert: Transfer canceled'
          end

        cp =
          if transfer.from.is_a?(Counterparty)
            transfer.from
          elsif transfer.to.is_a?(Counterparty)
            transfer.to
          end

        message =
          if transfer.cancelation_code == Transfer::PLAID_AUTO_VERIF_FAILED_CODE
            "We need more time to verify your #{cp.name || 'linked'} account. Your #{cents_to_dollars_string(transfer.amount_in_cents)} transfer will process tomorrow."
          elsif transfer.cancelation_code ==
                Transfer::PLAID_MANUAL_VERIF_FAILED_CODE
            "Don't let your micro deposits expire. Verify your #{cp.name || 'linked'} account now, and start sharing Zeta."
          elsif transfer.cancelation_code == Transfer::NSF_FAILED_CODE
            if transfer.retry_on_cancel
              "Your #{cp.name || 'linked'} account balance was less than your #{cents_to_dollars_string(transfer.amount_in_cents)} transfer. Don't worry, we'll try again tomorrow. Tap here if you need to edit your transfer."
            else
              "Your #{cp.name || 'linked'} account balance was less than your #{cents_to_dollars_string(transfer.amount_in_cents)} transfer."
            end
          else
            "Your#{transfer.astra? ? ' instant ' : ' '}transfer was canceled."
          end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: message,
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: message,
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'transfers',
              alert_id: alert.id,
              team_id: transfer.account.team&.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create

        TransferMailer.error(transfer: transfer, user: user).deliver
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
