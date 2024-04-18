module Activity
  module AdditionalOwners
    class ExistingUserInvited < Activity::Base
      include ApplicationHelper
      EVENT = 'additional_owner_existing_user_invited'

      def invitation
        @invitation ||= Invitation.find_by(id: meta['id'])
      end

      def process
        return unless invitation.present? && invitation.additional_owner?

        if user.device_tokens.active.present?
          PushNotifications::Creator.new(
            user: user,
            title:
              "🚀 You were invited to join #{possessive invitation.account.team.name} account!",
            body:
              "#{invitation.sender.name} invited you to their #{invitation.account.team.name} account. Tap to see the invite.",
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'teamHQ',
                team_id: invitation.account&.team&.id
              )
          ).create
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
