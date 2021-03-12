module Activity
  module Transfers
    class Errored < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_errored'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def alert_body
        if transfer.creator_id == user.id
          if transfer.recurring_transfer_id
            "Your #{
              transfer.recurring_transfer.frequency.humanize(capitalize: false)
            } transfer for #{
              cents_to_dollars_string transfer.amount_in_cents
            } was not completed. Tap for more information."
          else
            "Your transfer for #{
              cents_to_dollars_string transfer.amount_in_cents
            } was not completed. Tap for more information."
          end
        else
          if transfer.recurring_transfer_id
            "#{name_as_ownership transfer.creator.first_name} #{
              transfer.recurring_transfer.frequency.humanize(capitalize: false)
            } transfer for #{
              cents_to_dollars_string transfer.amount_in_cents
            } was not completed. Tap for more information."
          else
            "#{name_as_ownership transfer.creator.first_name} transfer for #{
              cents_to_dollars_string transfer.amount_in_cents
            } was not completed. Tap for more information."
          end
        end
      end

      def push_body
        if transfer.creator_id == user.id
          if transfer.error_category == 'counterparty'
            return 'Your transfer was not completed. Tap for more information.'
          end
          if transfer.recurring_transfer_id
            "There aren't enough funds to complete your #{
              transfer.recurring_transfer.frequency.humanize(capitalize: false)
            } #{
              cents_to_dollars_string transfer.amount_in_cents
            } transfer. Tap here to add funds."
          else
            "There aren't enough funds to complete your #{
              cents_to_dollars_string transfer.amount_in_cents
            } transfer. Tap here to add funds."
          end
        else
          if transfer.recurring_transfer_id
            "There aren't enough funds to complete #{
              name_as_ownership transfer.creator.first_name
            } #{
              transfer.recurring_transfer.frequency.humanize(capitalize: false)
            } #{
              cents_to_dollars_string transfer.amount_in_cents
            } transfer. Tap here to add funds."
          else
            "There aren't enough funds to complete #{
              name_as_ownership transfer.creator.first_name
            } #{
              cents_to_dollars_string transfer.amount_in_cents
            } transfer. Tap here to add funds."
          end
        end
      end

      def title
        if transfer.creator_id == user.id
          'Your transfer was canceled'
        else
          "#{
            name_as_ownership transfer.creator.first_name
          } transfer was canceled"
        end
      end

      def process
        return unless transfer
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers')
          )
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: push_body,
          event: EVENT,
          meta: meta.merge(grouping: 'transfers', alert_id: alert.id)
        ).create

        if transfer.creator.id == user.id
          TransferMailer.error(transfer: transfer, user: user).deliver
        end
      end

      def process_async
        process
      end
    end
  end
end
