module Mutations
  class EditInvitation < BaseMutation
    description "Creates an invitation for a user's partner"

    argument :id, ID, required: true
    argument :email, String, required: false
    argument :phone_number, String, required: false
    argument :resend, Boolean, required: false

    # Partner attrs
    argument :pending_partner_first_name, String, required: false
    argument :pending_partner_last_name, String, required: false
    argument :pending_relationship_status, String, required: false

    field :invitation, Types::InvitationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, email: nil, phone_number: nil, pending_partner_first_name: nil, pending_partner_last_name: nil, pending_relationship_status: nil, resend: false)
      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      invitation = current_user.invitations.unclaimed.find_by(id: id)

      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('id', 'could not be found')]
      ) unless invitation

      if email.present?
        inv_exists = Invitation.where(email: email).where.not(id: invitation.id).exists?
        user_exists = User.where(pfm_user_id: PfmUser.where(email: email).pluck(:id)).exists?
        return OpenStruct.new(
          invitation: nil,
          errors: [error_response('email', 'is already in use')]
        ) if inv_exists || user_exists

        return OpenStruct.new(
          invitation: nil,
          errors: [error_response('email', 'is invalid')]
        ) unless Devise.email_regexp.match?(email)

        invitation.update(email: email) if email.present?
      end

      if phone_number.present?
        inv_exists = Invitation.where(phone_number: phone_number).where.not(id: invitation.id).exists?
        user_exists = User.where(pfm_user_id: PfmUser.where(phone_number: phone_number).pluck(:id)).exists?
        return OpenStruct.new(
          invitation: nil,
          errors: [error_response('phone_number', 'is already in use')]
        ) if inv_exists || user_exists

        invitation.update(phone_number: phone_number) if phone_number.present?
      end

      current_user.update(pending_partner_first_name: pending_partner_first_name) if pending_partner_first_name.present?
      current_user.update(pending_partner_last_name: pending_partner_last_name) if pending_partner_last_name.present?
      current_user.update(pending_relationship_status: pending_relationship_status) if pending_relationship_status.present?

      if resend
        invitation.enqueue_delivery
      end

      OpenStruct.new(
        invitation: invitation,
        errors: []
      )
    end
  end
end