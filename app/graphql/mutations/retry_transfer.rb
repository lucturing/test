module Mutations
  class RetryTransfer < BaseMutation
    description 'Attempts to retry a given transfer'

    argument :id, String, required: true

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false

    self::Response =
      Struct.new(:ok, :errors) do
        def initialize(ok: true, error: nil)
          super(ok, [error].compact)
        end
      end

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

      if transfer.blank?
        return(
          Response.new(
            ok: false,
            error:
              error_response('id', 'Transfer with that ID could not be found.')
          )
        )
      end

      if transfer.retryable_by_user?(current_user)
        retrier = Transfers::CanceledRetrier.new(transfer: transfer)
        retrier.process
        return Response.new
      else
        return(
          Response.new(
            ok: false,
            error:
              error_response(
                'id',
                'Transfer could not be retried. Please create a new transfer instead.'
              )
          )
        )
      end
    end
  end
end
