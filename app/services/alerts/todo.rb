module Alerts
  class Todo
    TODO_CTAS = {
      account_not_yet_funded: 'Fund my account',
      add_anniversary: 'Enter anniversary',
      bill_reserve_changed: 'See bills',
      check_deposit_error: 'View check',
      check_deposit_returned: 'View check',
      counterparty_unlinked: 'Relink',
      create_first_goal_reminder: 'Get Started',
      external_account_unlinked: 'Relink',
      overdrawn_reminder: 'Add funds',
      link_micro_deposits: 'Verify account',
      low_balance_update: 'Add funds',
      low_bill_reserve_update: 'Add funds',
      pmf_survey_triggered: 'Share feedback'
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
