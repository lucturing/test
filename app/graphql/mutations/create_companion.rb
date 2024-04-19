module Mutations
  class CreateCompanion < BaseMutation
    description 'Create a companion object and run them for KYC'

    argument :account_id,
             ID,
             required: true,
             description: 'The account the companion is being added to'
    argument :date_of_birth,
             String,
             required: true,
             description: 'DoB in ISO8601 format (YYYY-MM-DD)'
    argument :email, String, required: true
    argument :first_name, String, required: true
    argument :identity_id,
             ID,
             required: true,
             description: 'The ID of the identity initialized for the companion'
    argument :last_name, String, required: true
    argument :phone_number, String, required: true
    argument :persona, String, required: false

    argument :ssn_last_4,
             String,
             required: true,
             description: 'The last 4 of the Social'
    argument :ssn_token,
             String,
             required: false,
             description: 'The tokenized SSN (if 18+)'

    # Address & Verification
    argument :city,
             String,
             required: true,
             description: "The companion's legal address city"
    argument :state,
             String,
             required: true,
             description: "The companion's legal address state"
    argument :street_address_1,
             String,
             required: true,
             description: "The companion's legal street address"
    argument :street_address_2, String, required: false
    argument :zipcode,
             String,
             required: true,
             description: "The companion's legal address zipcode"

    field :companion, Types::CompanionType, null: true
    field :account_application, Types::AccountApplicationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(identity_id:, account_id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            companion: nil,
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account = current_user.accounts.open.find_by(id: account_id)
      unless account
        return(
          OpenStruct.new(
            companion: nil,
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      identity = Identity.find_by(id: identity_id)

      creator =
        Companions::Creator.new(
          host: current_user,
          account: account,
          identity: identity,
          profile: args
        )
      creator.process

      if creator.errors.present?
        OpenStruct.new(
          companion: nil,
          account_application: nil,
          errors: service_errors(creator.errors)
        )
      else
        OpenStruct.new(
          companion: creator.companion,
          account_application: creator.account_application,
          errors: []
        )
      end
    end
  end
end
