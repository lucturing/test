module Activity
  module AdditionalOwners
    class InvitationCreated < Activity::Base
      EVENT = 'additional_owner_invitation_created'

      def invitation
        @invitation ||= Invitation.find_by(id: meta['id'])
      end

      def process
        return unless invitation.present? && invitation.additional_owner?
        return if invitation.sender_id == user.id

        InvitationMailer.additional_owner_notifier(user, invitation).deliver
        alert =
          Alert.create(
            user: user,
            title:
              "🚀 #{invitation.first_name} was invited to #{invitation.account.team.name}",
            subtitle:
              "We're waiting for #{invitation.first_name} to accept their invite. Tap to remind them.",
            event: EVENT,
            team: invitation.account&.team,
            meta: meta.merge(account_id: invitation.account_id)
          )
      end

      def process_async
        process
      end
    end
  end
end
