module Mutations
  class InitiatePassPhone < BaseMutation
    description 'Fast tracks invitation claiming for the signed in user to bring their partner online for pass the phone workflow'

    argument :claim_token,
             String,
             required: true,
             description:
               'The claim token of the invitation sent by the current user.'
    argument :platform, String, required: false

    field :partner,
          Types::UserType,
          null: true,
          description: 'The newly created partner'
    field :temp_pass,
          String,
          null: true,
          description: 'The temp pass needed to set a password for the new user'
    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'Any errors that occur during initiation'
    field :existing_pfm,
          Boolean,
          null: true,
          description: 'Whether the new partner was an existing pfm user or not'

    def resolve(claim_token:, platform: 'mobile')
      unless current_user
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('user', 'must be signed in')],
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end
      processor =
        Invitations::PassDeviceInitiator.new(
          current_user: current_user,
          claim_token: claim_token,
          request_ip: request_ip
        )
      processor.process

      if processor.errors.empty?
        OpenStruct.new(
          errors: [],
          partner: processor.user,
          temp_pass: processor.temp_pass,
          existing_pfm: false
        )
      else
        OpenStruct.new(
          partner: nil,
          errors: [
            error_response(
              processor.errors.first.keys.first,
              processor.errors.first.values.first
            )
          ],
          temp_pass: nil,
          existing_pfm: false
        )
      end
    end
  end
end
