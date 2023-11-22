module Mutations
  module Admin
    class CancelSubscription < BaseMutation
      argument :id, ID, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        subscription = Subscription.find_by(id: id)
        unless subscription
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        canceler =
          Subscriptions::Canceler.new(
            subscription: subscription,
            canceler: current_admin
          )
        canceler.process

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
