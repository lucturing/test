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

        features = account.enabled_bank_features

        if features.include?(feature)
          features.delete_if { |e| e == feature }
          SystemLog.create(
            context: 'info',
            event: 'feature_gate_disabled',
            object: account,
            message: "Feature '#{feature}' removed from account",
            data: {
              account_id: account.id,
              feature: feature
            }
          )
        else
          features.append(feature)
          SystemLog.create(
            context: 'info',
            event: 'feature_gate_enabled',
            object: account,
            message: "Feature '#{feature}' added to account",
            data: {
              account_id: account.id,
              feature: feature
            }
          )
        end

        if account.update(enabled_bank_features: features.uniq.compact)
          OpenStruct.new(account: account.reload, errors: [])
        else
          OpenStruct.new(
            account: ::Account.none,
            errors: [error_response('feature', 'could not be updated')]
          )
        end
      end
    end
  end
end
