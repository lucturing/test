module Activity
  module AdditionalOwners
    class ManualReviewOwnerNotifier < Activity::Base
      EVENT = 'additional_owner_manual_review_owner_notifier'

      def account_application
        @account_application ||= AccountApplication.find_by(id: meta['id'])
      end

      def process
        return unless account_application.present?
        invitations = account_application.invitations
        names =
          account_application
            .person_applications
            .manual_review
            .map(&:user)
            .map(&:first_name)
            .to_sentence
        alert =
          Alert.create(
            user: user,
            title: "We need more info for #{names}",
            subtitle: 'Tap to send them a reminder.',
            event: EVENT,
            team: invitation.account&.team,
            meta: meta
          )
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
