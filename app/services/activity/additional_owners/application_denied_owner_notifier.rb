module Activity
  module AdditionalOwners
    class ApplicationDeniedOwnerNotifier < Activity::Base
      EVENT = 'additional_owner_application_denied_owner_notifier'

      def account_application
        @account_application ||= AccountApplication.find_by(id: meta['id'])
      end

      def process
        return unless account_application.present?
        name = account_application.users.map(&:first_name).to_sentence
        alert =
          Alert.create(
            user: user,
            title: "We could not add #{name}",
            subtitle: "We've emailed them with more information.",
            event: EVENT,
            team: account_application.invitations.last&.account&.team,
            meta:
              meta.merge(
                account_id: account_application.invitations.last&.account_id
              )
          )
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
