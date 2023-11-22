module SubscriptionInvoices
  class DunningProcessor
    attr_reader :invoice, :no_notify

    delegate :subscription, :status, :date_of_billing, :account, to: :invoice

    def initialize(invoice:, no_notify: false)
      @invoice = invoice
      @no_notify = no_notify
    end

    def grace_period_exceeded?
      date_of_billing < SubscriptionInvoice::GRACE_PERIOD_DAYS.days.ago.to_date
    end

    def process
      return false unless status == SubscriptionInvoice::BILLING_ERROR_KEY

      unless subscription.active?
        invoice.update(
          billing_cancelation_reason: 'subscription not active',
          billing_canceled_at: Time.current,
          status: SubscriptionInvoice::DEAD_KEY
        )
        return true
      end

      unless grace_period_exceeded?
        # if this succeeds billing, the dunning was successful and will
        # not rerun. If this results failure again, it will retry on
        # the next run.
        reprocessor.process
        return true
      end

      if subscription.yearly?
        alt_plan =
          SubscriptionPlan.find_by(
            name: SubscriptionPlan::TIER_TWO_MONTHLY_RESUB_KEY
          )
        if alt_plan &&
             account.last_available_balance >= alt_plan.amount_in_cents
          downgrade_plan_to(alt_plan)
        else
          handle_termination
        end
      else
        handle_termination
      end
    end

    def reprocessor
      @reprocessor ||=
        SubscriptionInvoices::Processor.new(
          invoice: invoice,
          no_notify: no_notify
        )
    end

    def handle_termination
      invoice.update(
        billing_cancelation_reason: 'exceeded grace period',
        billing_canceled_at: Time.current,
        status: SubscriptionInvoice::DEAD_KEY
      )
      subscription_canceler.process(revoke_features_immediately: true)
      subscription.notify_subscribers
    end

    def subscription_canceler
      @subscription_canceler ||=
        Subscriptions::Canceler.new(
          subscription: subscription,
          code: Subscription::DUNNING_CANCEL_CODE,
          canceler: Admin.system_account
        )
    end

    def downgrade_plan_to(alt_plan)
      changer =
        Subscriptions::PlanChanger.new(
          subscription: subscription,
          new_plan: alt_plan,
          admin: Admin.system_account
        )
      changer.process
      if changer.errors.present?
        ErrorLog.create(
          message: 'A plan dunning downgrade failed to bill.',
          source: creator.new_sub,
          escalation: ErrorLog::SRE_ESCALATION
        )
        handle_termination
        Subscriptions::Canceler
          .new(
            subscription: subscription,
            code: Subscription::DUNNING_DOWNGRADE_FAILED_CODE,
            canceler: Admin.system_account
          )
          .process(revoke_features_immediately: true)
      end
    end
  end
end
