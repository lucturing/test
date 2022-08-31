module Mutations
  class RetryTransfer < BaseMutation
    description 'Attempts to retry a given transfer'

    argument :id, ID, required: true

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false

    self::Response =
      Struct.new(:ok, :errors) do
        def initialize(ok: true, error: nil, attribute: :id)
          super(
            ok,
            if error
              [{ path: ['attributes', attribute.to_s], message: error }]
            else
              []
            end
          )
        end
      end

    def resolve(id:)
      unless current_user.present?
        return(
          Response.new(ok: false, error: 'must be signed in', attribute: :user)
        )
      end

      transfer =
        Transfer
          .where(creator_id: current_user.all_relationship_user_ids)
          .find_by(id: id)

      if transfer.blank?
        return(
          Response.new(
            ok: false,
            error: 'Transfer with that ID could not be found.'
          )
        )
      end

      if transfer.retryable_by_user?(current_user)
        retrier =
          Transfers::UserRetrier.new(transfer: transfer, user: current_user)
        retrier.process

        return(
          Response.new(
            ok: retrier.errors.blank?,
            error: retrier.errors.join(', ').presence
          )
        )
      else
        return(
          Response.new(
            ok: false,
            error:
              'Transfer could not be retried. Please create a new transfer instead.'
          )
        )
      end
    end
  end
end
