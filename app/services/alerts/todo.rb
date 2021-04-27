module Alerts
  class Todo
    # Commented-out lines represent not-yet-implemented events
    TODO_CTAS = {
      partner_claimed: 'Send John some ❤️',
      partner_online: 'Say 👋.',
      # create-first-goal: "Get Started",
      bill_reserve_changed: "Ok. Let's do it!",
      account_not_yet_funded: 'Fund my account',
      # first-deposit: "Got it",
      # direct-deposit-reminder: "Set up direct deposit",
      # hold-period-change: "Make a deposit",
      low_bill_reserve_update: 'Add funds',
      low_balance_update: 'Add funds',
      pmf_survey_triggered: 'Share feedback',
      goal_target_reached: 'Celebrate with {{partner}}. 🥂',
      check_deposit_error: 'View check',
      check_deposit_returned: 'View check',
      transfer_errored: 'Add more funds',
      transfer_returned: 'View transfer',
      # payment-error: "Resend payment",
      # check-payment-returned: "Try again",
      new_admin_comment: 'Read full message',
      new_comment: 'Read full message',
      add_anniversary: 'Enter anniversary',
      holiday_valentines_day: 'Send love note'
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
