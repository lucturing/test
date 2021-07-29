module KpiRecords
  class DashboardPresenter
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
      else
        data
      end
    end

    def day_formatted
      {
        groupings: [
          { name: 'applications', data: applications_data },
          { name: 'accounts', data: accounts_data },
          { name: 'card', data: cards_data }
        ]
      }
    end

    def monthly_formatted
      {
        groupings: [
          { name: 'applications', data: applications_data },
          { name: 'accounts', data: accounts_data },
          { name: 'card', data: cards_data },
          { name: 'p & l', data: p_and_l_data }
        ]
      }
    end

    def applications_data
      applications_data = {}
      %w[
        apps_started_ct
        apps_submitted_ct
        apps_approved_ct
        apps_rejected_ct
        apps_manually_reviewed_ct
      ].map { |field| applications_data[field] = data[field] }
      applications_data
    end

    def accounts_data
      accounts_data = {}
      (
        if range_type == 'month'
          %w[
            active_accounts_ct
            currently_funded_account_ct
            currently_funded_account_perc
            total_account_value
            total_debit_transaction_value
          ]
        else
          %w[total_debit_transaction_value]
        end
      ).map { |field| accounts_data[field] = data[field] }
      accounts_data
    end

    def cards_data
      cards_data = {}
      %w[cards_created_ct card_spend_value].map do |field|
        cards_data[field] = data[field]
      end
      cards_data
    end

    def p_and_l_data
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
