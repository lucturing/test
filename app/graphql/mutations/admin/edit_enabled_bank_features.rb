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

        unless feature.present?
          return(
            OpenStruct.new(
              account: ::Account.none,
              errors: [error_response('feature', 'no feature was passed in')]
            )
          )
        end

        updater =
          Accounts::FeatureGate::Toggler.new(account: account, feature: feature)

        updater.process

        if updater.errors.empty?
          OpenStruct.new(account: account.reload, errors: [])
        else
          OpenStruct.new(account: ::Account.none, errors: updater.errors)
        end
      end
    end
  end
end
