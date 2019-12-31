module Mutations
  class CreateInvitation < BaseMutation
    description "Creates an invitation for a user's partner"

    argument :email, String, required: true
    argument :phone_number, String, required: true

    field :invitation, Types::InvitationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(email:, phone_number:)
      return OpenStruct.new(
        invitation: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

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