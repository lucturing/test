module Mutations
  class CreateCompanion < BaseMutation
    description 'Create a companion object and run them for KYC'

    argument :account_id,
             ID,
             required: true,
             description: 'The account the companion is being added to'
    argument :date_of_birth,
             String,
             required: false,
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
    argument :existing_user_id,
             ID,
             required: false,
             description:
               'The ID of an existing household user to add as a companion'
    argument :existing_companion_id,
             ID,
             required: false,
             description:
               'The ID of an existing household companion to add as a companion to this account'

    # Address & Verification
    argument :city,
             String,
             required: false,
             description: "The companion's legal address city"
    argument :state,
             String,
             required: false,
             description: "The companion's legal address state"
    argument :street_address_1,
             String,
             required: false,
             description: "The companion's legal street address"
    argument :street_address_2, String, required: false
    argument :zipcode,
             String,
             required: false,
             description: "The companion's legal address zipcode"

    field :companion, Types::CompanionType, null: true
    field :account_application, Types::AccountApplicationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      identity_id:,
      account_id:,
      existing_user_id: nil,
      existing_companion_id: nil,
      **args
    )
      unless current_user
        return(
          OpenStruct.new(
            companion: nil,
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      profile = args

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

      if existing_user_id.present?
        existing_user =
          current_user.household_partners.find_by(id: existing_user_id)
        unless existing_user
          return(
            OpenStruct.new(
              companion: nil,
              account_application: nil,
              errors: [
                error_response(
                  'existing_user_id',
                  'That user is not eligible to be added as a companion.'
                )
              ]
            )
          )
        end

        unless existing_user.identity_id == identity_id
          return(
            OpenStruct.new(
              companion: nil,
              account_application: nil,
              errors: [
                error_response(
                  'existing_user_id',
                  "That user doesn't match the provided identity."
                )
              ]
            )
          )
        end

        profile[:street_address_1] = existing_user.profile.street_address_1
        profile[:street_address_2] = existing_user.profile.street_address_2
        profile[:city] = existing_user.profile.city
        profile[:state] = existing_user.profile.state
        profile[:zipcode] = existing_user.profile.zipcode
        profile[:date_of_birth] = existing_user.profile.date_of_birth
      end

      if identity_id == current_user.identity_id
        return(
          OpenStruct.new(
            companion: nil,
            account_application: nil,
            errors: [
              error_response(
                'identity_id',
                "Sorry, you can't add yourself as a companion."
              )
            ]
          )
        )
      end

      if existing_companion_id.present?
        existing_companion =
          account.household.companions.find_by(id: existing_companion_id)
        unless existing_companion
          return(
            OpenStruct.new(
              companion: nil,
              account_application: nil,
              errors: [
                error_response(
                  'existing_companion_id',
                  'That user is not eligible to be added as a companion.'
                )
              ]
            )
          )
        end

        unless existing_companion.identity_id == identity_id
          return(
            OpenStruct.new(
              companion: nil,
              account_application: nil,
              errors: [
                error_response(
                  'existing_companion_id',
                  "That user doesn't match the provided identity."
                )
              ]
            )
          )
        end
        profile[:street_address_1] = existing_companion.street_address_1
        profile[:street_address_2] = existing_companion.street_address_2
        profile[:city] = existing_companion.city
        profile[:state] = existing_companion.state
        profile[:zipcode] = existing_companion.zipcode
        profile[:date_of_birth] = existing_companion.date_of_birth
        profile[:existing_avatar] = existing_companion.avatar
      end

      unless profile[:date_of_birth]
        return(
          OpenStruct.new(
            companion: nil,
            account_application: nil,
            errors: [
              error_response(
                'date_of_birth',
                "Please provide the companion's date of birth."
              )
            ]
          )
        )
      end

      creator =
        Companions::Creator.new(
          host: current_user,
          account:,
          identity_id:,
          profile:
        )
      creator.process

      if creator.errors.present?
        ErrorLog.create(
          message: 'Create Companion failed',
          data: {
            profile:,
            errors: creator.errors,
            existing_user_id:,
            identity_id:,
            account_id:
          }
        )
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
