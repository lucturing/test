module Mutations
  module Admin
    class EditEnabledBankFeatures < BaseMutation
      description 'Toggle on and off bank features'

      argument :account_id,
               ID,
               required: true,
               description: 'The account ID to update'
      argument :feature,
               Types::Enum::BankFeaturesType,
               required: true,
               description: 'The bank feature to toggle on or off'

      field :account,
            Types::AdminAccountType,
            null: true,
            description: 'The account being updated'
      field :errors,
            [Types::ErrorType],
            null: true,
            description:
              'Any errors from attemptying to modify enabled bank features'

      def resolve(account_id:, feature:)
        unless current_admin
          return(
            OpenStruct.new(
              account: ::Account.none,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = Account.find_by(id: account_id)

        unless account.present?
          return(
            OpenStruct.new(
              account: ::Account.none,
              errors: [error_response('account', 'could not be found')]
            )
          )
        end

        unless feature.present? && feature.in?(Bank::FEATURES.map(&:to_s))
          return(
            OpenStruct.new(
              account: ::Account.none,
              errors: [
                error_response('feature', 'no valid feature was passed in')
              ]
            )
          )
        end

        feature = account.bank_features.find_or_create_by(name: feature)
        if feature.active?
          feature.disable!(admin: current_admin, skip_override: true)
        else
          feature.enable!(admin: current_admin, skip_override: true)
        end

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
