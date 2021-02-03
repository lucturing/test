module Mutations
  class CreateCheckDeposit < BaseMutation
    description 'Create a check deposit'

    argument :front_image,
             ApolloUploadServer::Upload,
             required: true,
             description: 'The jpg image of the front of the check'
    argument :back_image,
             ApolloUploadServer::Upload,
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
             required: true, description: 'The amount (in cents) of the check'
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

    field :check_deposit, Types::CheckDepositType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            check_deposit: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if args[:amount_in_cents].to_i > CheckDeposit::DEPOSIT_LIMIT_IN_CENTS
        return(
          OpenStruct.new(
            check_deposit: nil,
            errors: [
              error_response(
                'amount_in_cents',
                'Exceeds your $25,000.00 limit for mobile check deposit.'
              )
            ]
          )
        )
      end

      creator = CheckDeposits::Creator.new(**args.merge(user: current_user))
      creator.process
      if creator.errors.present?
        log_event(
          name: 'check-deposit-creation-failed',
          source: 'Mutations::CreateCheckDeposit',
          data: { errors: creator.errors }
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
          data: { errors: model_errors(creator.obj) }
        )
        return(
          OpenStruct.new(check_deposit: nil, errors: model_errors(creator.obj))
        )
      end

      log_event(
        name: 'check-deposit-created',
        source: 'Mutations::CreateCheckDeposit',
        data: { id: creator.obj.id }
      )
      return OpenStruct.new(check_deposit: creator.obj, errors: [])
    end
  end
end
