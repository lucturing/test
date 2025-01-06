module Mutations
  module Admin
    class EditSubscription < BaseMutation
      argument :id, ID, required: true
      argument :plan_id, ID, required: true

      field :subscription, Types::BillingSubscriptionType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, plan_id:)
        unless current_admin
          return(
            OpenStruct.new(
              subscription: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        subscription = Subscription.find_by(id:)
        unless subscription
          return(
            OpenStruct.new(
              subscription: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end
        new_plan = SubscriptionPlan.find_by(id: plan_id)
        unless new_plan
          return(
            OpenStruct.new(
              subscription: nil,
              errors: [error_response('plan_id', 'could not be found')]
            )
          )
        end

        canceler =
          Subscriptions::PlanChanger.new(
            subscription:,
            new_plan:
          )
        canceler.process

        OpenStruct.new(subscription:, errors: [])
      end
    end
  end
end
