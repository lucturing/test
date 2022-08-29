module Activity
  module Transfers
    class BillInfoTransferCreated < Activity::Base
      include ApplicationHelper

      #deprecated

      EVENT = 'bill_info_transfer_created'

      def process
        sender = user.partner
        bill_info = user.accounts.not_closed.last.bill_info
        if bill_info.shared_split_data.map { |seg| seg['percentage'] }.uniq == [
             100
           ]
          return
        end
        split_segment =
          bill_info.shared_split_data.select do |seg|
            seg['userId'].to_s == user.id.to_s
          end[
            0
          ] || {}
        contrib_perc = split_segment['percentage'].to_i

        return unless contrib_perc > 0

        total = bill_info.data.map { |seg| seg['amountInCents'] }.sum
        portion = total * (100 - contrib_perc) / 100

        title = 'Account funded 💰.'

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle:
              "Hey, #{
                sender.first_name
              } used Zeta to help you both figure out how much to deposit each month. Your monthly contribution is #{
                cents_to_dollars_string(portion)
              }.",
            event: EVENT,
            meta: meta.merge(grouping: 'bill_reserve'),
            expires_at: 10.days.from_now,
            team: user.accounts.not_closed.last.team
          )

        if user.push_partner_alerts?
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: "Now it's your turn. Tap to set up your contribution.",
            event: EVENT,
            no_rollup: true,
            meta:
              meta.merge(
                grouping: 'bill_reserve',
                alert_id: alert.id,
                team_id: user.accounts.not_closed.last.team.id
              )
          ).create
        end
      end

      def process_async
        process
      end
    end
  end
end
