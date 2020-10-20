module KpiRecords
  class CohortPresenter
    attr_reader :record
    delegate :range_type, to: :record

    def initialize(record:)
      @record = record
    end

    def data
      @data ||= OpenStruct.new(record.data)
    end

    def present
      record.data = enriched_data
      record
    end

    def enriched_data
      if range_type == 'month'
        monthly_formatted
      elsif range_type == 'day'
        day_formatted
      elsif range_type == 'alltime'
        monthly_formatted
      else
        data
      end
    end

    def day_formatted
      {
        groupings: [
          { name: 'Top Line', data: top_line },
          { name: 'Retention', data: retention },
          { name: 'App Engagement', data: app_engagement },
          { name: 'Account Engagement', data: account_engagement },
          { name: 'P & L', data: p_and_l }
        ]
      }
    end

    def monthly_formatted
      {
        groupings: [
          { name: 'Top Line', data: top_line },
          { name: 'Retention', data: retention },
          { name: 'App Engagement', data: app_engagement },
          { name: 'Account Engagement', data: account_engagement },
          { name: 'P & L', data: p_and_l }
        ]
      }
    end

    def top_line
      d = {}
      %w[
        apps_submitted_ct
        apps_approved_ct
        apps_rejected_ct
        apps_manual_review_ct
        avg_to_submit_days
        avg_to_approval_days
      ].map { |field| d[field] = data[field] }
      d
    end

    def retention
      d = {}
      %w[accounts_funded_perc accounts_with_transaction_ct].map do |field|
        d[field] = data[field]
      end
      d
    end

    def app_engagement
      d = {}
      %w[
        avg_engagement_per_couple_days
        med_engagement_per_couple_days
        couples_with_active_goals_ct
        avg_active_goals_per_couple_ct
        med_active_goals_per_couple_ct
        couples_who_sent_memos_ct
        couples_with_bill_reserve_ct
      ].map { |field| d[field] = data[field] }
      d
    end

    def account_engagement
      d = {}
      %w[
        couples_with_recurring_credit_ct
        avg_recurring_credit_amount_in_cents
        med_recurring_credit_amount_in_cents
      ].map { |field| d[field] = data[field] }
      d
    end

    def p_and_l
      p_and_l_data = {}
      %w[
        baas_interchange_in_cents
        baas_app_fees_in_cents
        baas_account_fees_in_cents
        baas_card_fees_in_cents
      ].map { |field| p_and_l_data[field] = data[field] }
      p_and_l_data['profit'] =
        data.baas_interchange_in_cents - data.baas_app_fees_in_cents -
          data.baas_account_fees_in_cents - data.baas_account_fees_in_cents
      p_and_l_data
    end
  end
end
