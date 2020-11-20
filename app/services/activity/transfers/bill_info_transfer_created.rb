module Activity
  module Transfers
    class BillInfoTransferCreated < Activity::Base
      include ApplicationHelper

      EVENT = 'bill_info_transfer_created'

      def process
        sender = user.partner
        bill_info = user.relationships.active.last.bill_info
        if bill_info.shared_split_data.map { |seg| seg['percentage'] }.uniq ==
             [100]
          return
        end
        split_segment =
          bill_info.shared_split_data.select do |seg|
            seg['userId'] == user.id.to_s
          end[
            0
          ] || {}
        contrib_perc = split_segment['percentage'].to_i

        return unless contrib_perc > 0

        total = bill_info.data.map { |seg| seg['amountInCents'] }.sum
        portion = total * (100 - contrib_perc) / 100

        convo =
          Conversation.create(
            subject: 'FUND ACCOUNT',
            helpdesk: true,
            chat_enabled: true,
            code: Conversation::GENERAL_CODE
          )
        convo.user_conversations.create(user_id: sender.id)
        convo.user_conversations.create(user_id: user.id)
        msg =
          "Hey #{user.first_name}, #{
            sender.first_name
          } used Zeta to help you both figure out how much to deposit each month. Your monthly contribution is #{
            cents_to_dollars_string(portion)
          }. They've already setup their contribution. Let me know if you need help doing the same."
        Comment.create(
          body: msg, creator: Admin.system_account, conversation: convo
        )

        Comment.create(
          body: 'Tap to set up transfer',
          creator: Admin.system_account,
          conversation: convo,
          link_target: 'zeta:fund_account_partner'
        )

        Alert.create(
          user: user,
          title: "#{sender.first_name} funded the account.",
          subtitle: "Now it's your turn. Tap to set up your contribution",
          event: EVENT,
          expires_at: 10.days.from_now
        )
      end

      def process_async
        process
      end
    end
  end
end
