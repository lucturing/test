module Activity
  module AdditionalOwners
    class Approved < Activity::Base
      EVENT = 'additional_owner_approved'

      def account_app
        @account_app ||= AccountApplication.find_by(id: meta['id'])
      end

      def user
        account_app.person_applications.first.user
      end

      def account
        account_app.result_account
      end

      def process
        return if account_app.skip_notifications?
        existing_events =
          ActivityEvent.where(user: user, event: EVENT).where.not(id: id)

        if existing_events.select { |ae| ae.meta['id'] == meta['id'] }.present?
          return
        end

        AccountApplicationMailer.additional_approved(
          user: user,
          account: account
        ).deliver

        account_app
          .result_account
          .users
          .map do |u|
            next if u.id == user.id # dont alert the user that was just added
            Alert.create(
              user: u,
              title: "🚀 #{user.first_name} was added to #{account.team.name}",
              subtitle: "#{user.first_name} accepted their invite.",
              event: EVENT,
              team: account.team,
              meta: meta.merge(account_id: account.id)
            )
          end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
