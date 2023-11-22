class AutomationPlusMailer < ApplicationMailer
  include ApplicationHelper
  include RouteHelper

  def automation_instance_failed(user:, automation_instance:)
    @user = user
    @automation_instance = automation_instance
    @automation = automation_instance.automation
    @cta_url = show_automation_instance_url(automation_instance)
    @stream_name =
      @automation.recurring_item_stream&.merchant_name || @automation.name
    @stream_range = automation_instance.transaction_detection_range
    @insufficient_tx_detected =
      automation_instance.matching_trans_with_low_amount.exists?

    headers['X-MC-Tags'] = 'automation-instance-failed'

    if user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'direct_deposit'
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Action required: Your #{@automation.name} automation expired"
    )
  end

  def automation_instance_delayed(user:, automation_instance:)
    @user = user
    @automation_instance = automation_instance
    @automation = automation_instance.automation
    @cta_url = show_automation_instance_url(automation_instance)
    @stream_name =
      @automation.recurring_item_stream&.merchant_name || @automation.name
    @insufficient_tx_detected =
      automation_instance.matching_trans_with_low_amount.exists?

    headers['X-MC-Tags'] = 'automation-instance-delayed'

    if user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'automation_instance_delayed'
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Update about your #{@automation.name} automation"
    )
  end

  def automation_instance_succeeded(
    user:,
    automation_instance:,
    disbursements: []
  )
    @user = user
    @automation_instance = automation_instance
    @automation = automation_instance.automation
    results =
      disbursements.presence ||
        automation_instance.enriched_results_for(user: user)
    @bill_disbursements =
      results.filter { |result| result.to_type == 'BillReserve' }
    @goal_disbursements = results.filter { |result| result.to_type == 'Goal' }
    @account_disbursements =
      results.filter do |result|
        result.to_type == 'Account' || result.to_type == 'Counterparty'
      end
    @cta_url = show_automation_instance_url(automation_instance)

    headers['X-MC-Tags'] = 'automation-instance-succeeded'

    if user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AutomationPlusMailer',
        mailer: 'automation_instance_succeeded'
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "Your #{automation_instance.automation.name} automation is on its way"
    )
  end

  def enabled(user:, feature_access:, group_type:, plan:, pricing:)
    unless feature_access&.enabled?
      ErrorLog.create(
        message:
          'Cannot send Automation+ enabled email for disabled feature access',
        location: "#{self.class}#enabled",
        source: feature_access,
        data: {
          user_id: user.id,
          feature_access_id: feature_access.id,
          group_type: group_type,
          plan: plan,
          pricing: pricing
        }
      )
      return false
    end

    @user = user
    @team = feature_access.owner
    @group_type = group_type
    @plan = plan
    @pricing = pricing

    # For now: 30 days from automation feature enabled. Update this once we implement subscriptions for real
    @trial_end_date = feature_access.activated_at + 30.days
    @cta_url = zetaplus_url

    headers['X-MC-Tags'] = 'automation-plus-enabled'

    if user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AutomationPlusMailer',
        mailer: 'enabled'
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Automation+ Free Trial Starts Now!'
    )
  end

  def plan_changes(user:)
    @user = user
    @subscription =
      user
        .households
        .map { |h| h.subscriptions.active }
        .flatten
        .uniq
        .sort_by(&:created_at)
        .first
    return false unless @subscription && @subscription.amount_in_cents > 0
    @show_transition_copy = @subscription.amount_in_cents.in?([499, 4188])

    headers['X-MC-Tags'] = 'automation-plus-plan-changes'
    if user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AutomationPlusMailer',
        mailer: 'plan_changes'
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: ''
    )
  end

  def automation_instance_succeeded_correction(
    user:,
    automation_instance:,
    disbursements: []
  )
    @user = user
    @automation_instance = automation_instance
    @automation = automation_instance.automation
    results =
      disbursements.presence ||
        automation_instance.enriched_results_for(user: user)
    @bill_disbursements =
      results.filter { |result| result.to_type == 'BillReserve' }
    @goal_disbursements = results.filter { |result| result.to_type == 'Goal' }
    @account_disbursements =
      results.filter do |result|
        result.to_type == 'Account' || result.to_type == 'Counterparty'
      end
    @cta_url = show_automation_instance_url(automation_instance)

    headers['X-MC-Tags'] = 'automation-instance-succeeded-correction'

    if user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'automation_instance_succeeded_correction'
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "Correction: Your #{automation_instance.automation.name} automation ran successfully"
    )
  end
end
