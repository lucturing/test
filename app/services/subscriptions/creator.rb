module Subscriptions
  class Creator
    attr_reader :household, :subscription_plan, :subscription, :errors

    def initialize(household:, subscription_plan:, billing_account: nil)
      @household = household
      @subscription_plan = subscription_plan
      @billing_account = billing_account
      @errors = []
    end

    def process
      if household
           .subscriptions
           .active
           .where(subscription_plan: subscription_plan)
           .exists?
        @errors << {
          field: 'billing_account',
          error: 'You already have an active subscription to this plan.'
        }
        return
      end
      if subscription.save
        if subscription_plan.bill_immediately?
          charger =
            SubscriptionInvoices::Processor.new(
              invoice: subscription.subscription_invoices.first
            )
          charger.process
          if charger.invoice.completed?
            enable_features
          else
            @errors << {
              field: 'billing_account',
              error:
                'We were unable to process your subscription payment at this time. Please ensure you have enough funds and try again.'
            }
            return
          end
        else
          enable_features
          household.members.map do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::ZetaPlus::Enabled::EVENT,
              meta: {
                async: true,
                subscription_id: subscription.id,
                team_id: billing_account&.team&.id
              }
            )
          end
        end
      else
        @errors = subscription.errors
      end
    end

    def enable_features
      household
        .teams
        .active
        .map do |team|
          subscription_plan.feature_set.map do |feature|
            Features::Flipper.new(
              owner: team,
              feature: TeamFeature.find_by(name: feature)
            ).enable
          end
        end
    end

    def subscription
      @subscription ||=
        Subscription.new(
          billing_account: billing_account,
          subscription_plan: subscription_plan,
          amount_in_cents: subscription_plan.amount_in_cents,
          free_trial_ends_on: first_billing_date,
          first_billing_date: first_billing_date,
          status: 'active',
          subscriber: household
        )
    end

    private

    def billing_account
      @billing_account ||=
        household.accounts.open.joint.first || household.accounts.open.last
    end

    def first_billing_date
      @first_billing_date ||= subscription_plan.calc_billing_start_date
    end
  end
end
