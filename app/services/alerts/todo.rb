module Alerts
  class Todo
    TODO_CTAS = {
      account_not_yet_funded: 'Fund my account',
      add_anniversary: 'Enter anniversary',
      bill_info_transfer_created: 'Add funds',
      bill_reserve_changed: "Ok. Let's do it!",
      check_deposit_error: 'View check',
      check_deposit_returned: 'View check',
      counterparty_unlinked: 'Relink',
      create_first_goal_reminder: 'Get Started',
      direct_deposit_reminder: 'Set up direct deposit',
      external_account_unlinked: 'Relink',
      fbo_reminder: 'Opt-in',
      first_ach_deposit_posted: 'Got it',
      goal_target_reached: 'Celebrate with {{partner}}. 🥂',
      hold_period_changed: 'Make a deposit',
      holiday_valentines_day: 'Send love note',
      link_micro_deposits: 'Verify account',
      low_balance_update: 'Add funds',
      low_bill_reserve_update: 'Add funds',
      new_admin_comment: 'Read',
      new_comment: 'Read',
      partner_claimed: 'Send {{partner}} some ❤️',
      partner_online: 'Say 👋.',
      payment_errored: 'Resend payment',
      payment_returned: 'Try again',
      pmf_survey_triggered: 'Share feedback',
      set_bill_reserve_reminder: "Ok. Let's do it!",
      transfer_canceled_nsf: 'Try again',
      transfer_canceled: 'View transfer',
      transfer_errored: 'View transfer',
      transfer_returned: 'View transfer',
      upgrade_app: 'Upgrade'
    }.with_indifferent_access.freeze

    def self.is_todo?(alert)
      TODO_CTAS[alert&.event].present?
    end

    def self.cta_for(alert)
      event = alert.event
      cta = TODO_CTAS[event]
      return if cta.blank?
      return cta unless cta.match? '{{partner}}'

      partner_first_name = alert.user&.partner&.first_name || ''
      cta.gsub('{{partner}}', partner_first_name)
    end
  end
end
