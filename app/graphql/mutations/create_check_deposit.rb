module Mutations
  class CreateCheckDeposit < BaseMutation
    description 'Create a check deposit'

    argument :front_image_asset,
             Types::Input::AssetInputType,
             required: true,
             description: 'The jpg image of the front of the check'
    argument :back_image_asset,
             Types::Input::AssetInputType,
             required: true,
             description: 'The jpg image of the back of the check'

    argument :to_id,
             ID,
             required: true,
             description: 'The ID of the `to` object to deposit to'
    argument :to_type,
             String,
             required: true,
             description: 'The class of the `to` object to deposit to'
    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount (in cents) of the check'
    argument :memo,
             String,
             required: false,
             description: 'Any memo you want to attach to the check deposit'
    argument :os_name,
             Types::Enum::OsType,
             required: true,
             description: 'The operating system the user is uploading from'
    argument :os_version,
             String,
             required: true,
             description:
               'The major version number of the operating system the upload is from (e.g. "12", "7", etc). Allows "unknown" as well.'
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'

    field :check_deposit, Types::CheckDepositType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      # blackout_start = ActiveSupport::TimeZone[Banks::Zeta::TZ].parse('2025-03-01 23:00:00')
      # blackout_end = ActiveSupport::TimeZone[Banks::Zeta::TZ].parse('2025-03-02 17:00:00')

      # if (blackout_start..blackout_end).cover?(Time.current)
      unless current_user&.id.in?([277, 279])
        return OpenStruct.new(
          check_deposit: nil,
          errors: [
            error_response(
              'to_id',
              'Zeta is no longer accepting check deposits. See https://www.askzeta.com for more details.'
            )
          ]
        )
      end

      unless current_user
        return(
          OpenStruct.new(
            check_deposit: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if args[:idempotency_key].present?
        begin
          IdempotencyKey.create(
            key: args[:idempotency_key],
            location: self.class.name,
            user_id: current_user.id
          )
        rescue ActiveRecord::RecordNotUnique
          return(
            OpenStruct.new(
              check_deposit: nil,
              errors: [
                error_response(
                  'idempotency_key',
                  'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
                )
              ]
            )
          )
        end
      end

      creator =
        CheckDeposits::Creator.new(
          **args.except(:idempotency_key).merge(user: current_user)
        )
      creator.process
      if creator.errors.present?
        log_event(
          name: 'check-deposit-creation-failed',
          source: 'Mutations::CreateCheckDeposit',
          data: {
            errors: creator.errors
          }
        )
        return(
          OpenStruct.new(
            check_deposit: nil,
            errors:
              creator.errors.map do |err|
                error_response(err.keys[0].to_s, err.values[0])
              end
          )
        )
      end

      unless creator.obj.id.present?
        log_event(
          name: 'check-deposit-creation-failed',
          source: 'Mutations::CreateCheckDeposit',
          data: {
            errors: model_errors(creator.obj)
          }
        )
        return(
          OpenStruct.new(check_deposit: nil,
                         errors: model_errors(creator.obj))
        )
      end

      log_event(
        name: 'check-deposit-created',
        source: 'Mutations::CreateCheckDeposit',
        data: {
          id: creator.obj.id
        }
      )
      OpenStruct.new(check_deposit: creator.obj, errors: [])
    end
  end
end
