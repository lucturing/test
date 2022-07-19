module Activity
  module Users
    class AccountLocked < Activity::Base
      EVENT = 'user_account_locked'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def lock_causing_object
        return nil unless meta['lock_causing_object_type']
        @lock_causing_object ||=
          meta['lock_causing_object_type'].constantize.find_by(
            id: meta['lock_causing_object_id']
          )
      end

      def message
        if lock_causing_object&.is_a?(Transfer) &&
             lock_causing_object.from.is_a?(Counterparty)
          "Hi #{user.first_name} and #{user.partner.first_name}, for security purposes your Zeta Joint Card account has been locked due to a failed transfer from #{lock_causing_object.from&.nickname || 'a linked institution'}. You will no longer be able to use your account or debit cards until we've had a chance to review this account.  To perform the review, we'll need both of the following documents from you.\n
             • Govt-issued ID
             • Most recent bank statement for your #{lock_causing_object.from&.nickname || 'linked institution'} account
             \n
             We appreciate your help in keeping your account safe!"
        elsif lock_causing_object&.is_a?(Counterparty)
          "Hi #{user.first_name} and #{user.partner.first_name}, for security purposes your Zeta Joint Card account has been locked so we can work with you to verify ownership of #{lock_causing_object.nickname || 'your linked institution'}. You will no longer be able to use your account or debit cards until we've had a chance to review this account.  To perform the review, we'll need both of the following documents from you.\n
             • Govt-issued ID
             • Most recent bank statement for your #{lock_causing_object.nickname || 'linked institution'} account
             \n
             We appreciate your help in keeping your account safe!"
        elsif lock_causing_object&.is_a?(CheckDeposit)
          "Hi #{user.first_name} and #{user.partner.first_name}, for security purposes your Zeta Joint Card account has been locked and is under review due to activity. You will no longer be able to use your account and any debit cards for that account."
        else
          "Hi #{user.first_name} and #{
            user.partner.first_name
          }, your Zeta Joint Card account has been locked and you will no longer be able to use your account and any debit cards for that account."
        end
      end

      def process
        notify_team
        notify_user
      end

      def notify_user
        existing_locked_convo =
          Conversation
            .joins(:users)
            .where(users: account.users)
            .where.not(status: :locked)
            .find_by(code: Conversation::LOCKED_CODE)

        if existing_locked_convo
          Comment.create(
            body: message,
            creator: Admin.system_account,
            conversation: existing_locked_convo
          )
        else
          convo =
            Conversation.create(
              subject: Conversation::LOCKED_SUBJECT,
              helpdesk: true,
              chat_enabled: true,
              code: Conversation::LOCKED_CODE
            )

          account.users.map do |u|
            convo.user_conversations.create(user_id: u.id)
          end

          Comment.create(
            body: message,
            creator: Admin.system_account,
            conversation: convo
          )
        end
      end

      def notify_team
        SlackNotifier.send(
          "Users ##{user.id} and ##{user.partner.id} with Account ##{
            account.id
          } has just been locked. https://jarvis.askzeta.com/users/show?id=#{
            user.id
          }",
          eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
        )
      end

      def process_async
        process # no need for async
      end
    end
  end
end
