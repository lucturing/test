module Activity
  module AdditionalOwners
    class InviteeDeclined < Activity::Base
      include ApplicationHelper
      EVENT = 'additional_owner_invitee_declined'

      def invitation
        @invitation ||= Invitation.find_by(id: meta['id'])
      end

      def process
        return unless invitation.present? && invitation.additional_owner?

        alert =
          Alert.create(
            user: user,
            title: '🚀 Your Zeta Joint Account invitation',
            subtitle:
              "#{invitation.first_name} #{invitation.last_name} has declined the invitation. You can invite additional members from your account members page in the settings.",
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
