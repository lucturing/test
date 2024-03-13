module Activity
  module AdditionalOwners
    class InviteArchivedDueToFraud < Activity::Base
      EVENT = 'additional_owner_application_invite_archived_due_to_fraud'

      def invitation
        @invitation ||= Invitation.find_by(id: meta['id'])
      end

      def process
        return unless invitation.present?
        alert =
          Alert.create(
            user: user,
            title: "We could not add #{invitation.first_name}",
            subtitle: "We've emailed them with more information.",
            event: EVENT,
            team: invitation.account&.team,
            meta: meta.merge(account_id: invitation.account_id)
          )
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
