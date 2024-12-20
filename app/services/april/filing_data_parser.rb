module April
  class FilingDataParser
    attr_reader :data

    def initialize(data:)
      @data = data
    end

    def operational_data
      @operational_data ||= data.userData.dig('operational', 'userReturnData')
    end

    def computed_data
      @computed_data ||= data.userData.dig('computed')
    end

    def state_status
      operational_data.dig('stateUserReturnDetailedInfo', 'returnStatus')
    end

    def state_tax_liability
      operational_data.dig(
        'stateUserReturnDetailedInfo',
        'currentlyCalculatedTaxLiability'
      )
    end

    def state_submission_date
      d =
        operational_data.dig(
          'stateUserReturnDetailedInfo',
          'lastSubmissionDate'
        )
      if d.present?
        begin
          Time.at(d.to_f)
        rescue StandardError
          d
        end
      else
        d
      end
    end

    def fed_submission_date
      d =
        operational_data.dig(
          'federalUserReturnDetailedInfo',
          'lastSubmissionDate'
        )
      if d.present?
        begin
          Time.at(d.to_f)
        rescue StandardError
          d
        end
      else
        d
      end
    end

    def fed_status
      operational_data.dig('federalUserReturnDetailedInfo', 'returnStatus')
    end

    def fed_tax_liability
      operational_data.dig(
        'federalUserReturnDetailedInfo',
        'currentlyCalculatedTaxLiability'
      )
    end

    def not_started?
      return true if data.nil?

      operational_data.dig('appStatus') == 'NOT_STARTED'
    end

    def filing_status
      operational_data.dig('filingStatus')
    end

    def filing_state
      operational_data.dig('stateFiledIn')
    end

    def filing_state_taxes?
      operational_data.dig('isFilingStateTaxes')
    end

    def all_accepted?
      state_status&.include?('ACCEPTED') && fed_status&.include?('ACCEPTED')
    end

    def federal_accepted?
      fed_status&.include?('ACCEPTED')
    end

    def atleast_one_filed?
      if fed_status
        fed_status&.include?('FILED') && !fed_status&.include?('NOT')
      elsif state_status
        state_status&.include?('FILED') && !state_status&.include?('NOT')
      else
        false
      end
    end

    def atleast_one_rejected?
      state_status&.include?('REJECTED') || fed_status&.include?('REJECTED')
    end

    def atleast_one_in_progress?
      state_status&.include?('QUESTIONNAIRE') ||
        fed_status&.include?('QUESTIONNAIRE_IN_PROGRESS') || fed_status.present?
    end

    def atleast_one_canceled?
      state_status&.include?('CANCELLED') || fed_status&.include?('CANCELLED')
    end
  end
end
