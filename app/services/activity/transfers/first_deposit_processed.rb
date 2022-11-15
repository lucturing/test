module Activity
  module Transfers
    class FirstDepositProcessed < Activity::Base
      EVENT = 'first_ach_deposit_processed'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def transfer
        @transfer ||= Transfer.find_by(id: meta['transfer_id'])
      end

      def title
        if account.joint?
          "#{user.first_name} - You’re Making Money Moves"
        elsif account.individual?
          "#{user.first_name} - It's happening 👀"
        end
      end

      def process
        body = 'Your first Zeta transfer is in progress 🙌'

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            source: transfer,
            event: EVENT,
            meta: meta.merge(grouping: 'transfers'),
            team: team
          )

        if team.push_updates_to?(user: user, type: :push_new_charges)
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'transfers',
                transfer_id: transfer.id,
                alert_id: alert.id,
                team_id: team&.id
              ),
            no_rollup: true,
            priority: 'high'
          ).create
        end
      end

      def process_async
        process
      end

      private

      def team
        @team ||= account.team
      end
    end
  end
end
