module Mutations
  class RetryTransfer < BaseMutation
    description 'Attempts to retry a given transfer'

    argument :id, String, required: true

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false

    def resolve(id:)
      unless current_user.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      transfer = Transfer.where(creator: current_user).find_by(id: id)

      if transfer.retryable_by_user?(current_user)
        retrier = Transfers::CanceledRetrier.new(transfer: transfer)
        retrier.process
        binding.pry
        OpenStruct.new(ok: true, errors: [])
      else
        return(
          OpenStruct.new(
            ok: false,
            errors: [
              error_response(
                'id',
                'Transfer could not be retried. Please create a new transfer instead.'
              )
            ]
          )
        )
      end
    end
  end
end
