module Subscriptions
  class Creator
    attr_reader :household,
                :subscription_plan,
                :creator,
                :errors,
                :charger,
                :first_invoice,
                :no_notify

    def initialize(
      household:,
      subscription_plan:,
      creator: nil,
      billing_account: nil,
      first_billing_date: nil,
      no_notify: false
    )
      @household = household
      @subscription_plan = subscription_plan
      @creator = creator
      @billing_account = billing_account
      @first_billing_date = first_billing_date
      @no_notify = no_notify
      @errors = []
    end

    def process
      @errors << {
        field: 'billing_account',
        error: 'Zeta is not accepting new subscriptions at this time.'
      }
      return false

      if household.subscriptions.active.exists?
        @errors << {
          field: 'billing_account',
          error: 'You already have an active subscription to this plan.'
        }
        return false
      end

      unless subscription.save
        @errors = subscription.errors
        return false
      end

      if subscription_plan.bill_immediately?
        @first_invoice = subscription.reload.subscription_invoices.first
        if first_invoice
          @charger = SubscriptionInvoices::Processor.new(invoice: first_invoice)
          charger.process

          unless charger.invoice.completed?
            Subscriptions::Canceler
              .new(
                subscription: subscription.reload,
                canceler: Admin.system_account
              )
              .process(revoke_features_immediately: true)
            @errors << {
              field: 'billing_account',
              error:
                'We were unable to process your subscription payment at this time. Please ensure you have enough funds and try again.'
            }
            return false
          end
        else
          @errors << {
            field: 'billing_account',
            error:
              'We were unable to process your subscription payment at this time. Please contact your Concierge.'
          }
          return false
        end
      else
        # free trial
        unless no_notify
          household.members.map do |user|
            ActivityEvent.create(
              user:,
              event: Activity::ZetaPlus::Enabled::EVENT,
              meta: {
                async: true,
                subscription_id: subscription.id,
                team_id: billing_account&.team&.id
              }
            )
          end
        end
      end

      Subscriptions::ZetaPlusFeatureManager.new(subscription:)
                                           .enable
    end

    def subscription
      @subscription ||=
        Subscription.new(
          creator:,
          billing_account:,
          subscription_plan:,
          amount_in_cents: subscription_plan.amount_in_cents,
          free_trial_ends_on: first_billing_date,
          first_billing_date:,
          status: 'active',
          subscriber: household
        )
    end

    private

    def billing_account
      @billing_account ||=
        household.accounts.open.joint.first || household.accounts.open.last
    end

    # this is potentially preset by #initialize on purpose. see Subscriptions::PlanChanger
    def first_billing_date
      @first_billing_date ||= subscription_plan.calc_billing_start_date
    end
  end
end
