module Mutations
  class CreateInvitation < BaseMutation
    description "Creates an invitation for a user's partner"

    argument :email, String, required: true
    argument :phone_number, String, required: true

    # Partner attrs
    argument :pending_partner_first_name, String, required: false
    argument :pending_partner_last_name, String, required: false
    argument :pending_relationship_status, String, required: false

    field :invitation, Types::InvitationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(email:, phone_number:, pending_partner_first_name: nil, pending_partner_last_name: nil, pending_relationship_status: nil)
      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('user', 'already has a partner')]
      ) if current_user.partner

      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('phone_number', 'is invalid')]
      ) if phone_number.empty?

      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('email', 'is invalid')]
      ) if email.empty? || !Devise.email_regexp.match?(email)

      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('email', 'has been previously invited')]
      ) if Invitation.exists?(email: email)

      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('phone_number', 'has been previously invited')]
      ) if Invitation.exists?(phone_number: phone_number)

      current_user.update(pending_partner_first_name: pending_partner_first_name) if pending_partner_first_name.present?
      current_user.update(pending_partner_last_name: pending_partner_last_name) if pending_partner_last_name.present?
      current_user.update(pending_relationship_status: pending_relationship_status) if pending_relationship_status.present?

      invitation = Invitation.create(
        sender: current_user,
        email: email,
        phone_number: phone_number
      )

      if invitation.persisted?
        OpenStruct.new(
          invitation: invitation,
          errors: []
        )
      else
        OpenStruct.new(
          invitation: nil,
          errors: model_errors(invitation)
        )
      end
    end
  end
end