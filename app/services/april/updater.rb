module April
  class Updater
    attr_reader :tax_filing, :retriever, :parser

    delegate :filing_status,
             :all_accepted?,
             :atleast_one_filed?,
             :atleast_one_rejected?,
             :atleast_one_in_progress?,
             :atleast_one_canceled?,
             :not_started?,
             :state_status,
             :federal_accepted?,
             :fed_status,
             :state_submission_date,
             :fed_submission_date,
             :fed_tax_liability,
             :state_tax_liability,
             :filing_state,
             :filing_state_taxes?,
             to: :parser

    def initialize(tax_filing:)
      @tax_filing = tax_filing
    end

    def parser
      @parser ||= FilingDataParser.new(data: retriever.filing_data)
    end

    def retriever
      @retriever ||= FilingDataRetriever.new(tax_filing:)
    end

    def process
      update_estimations
      return if not_started?

      update_filings
    end

    def update_estimations
      unless retriever.estimation_data&.status&.dig('httpCode') == 200
        return false
      end

      data = retriever.estimation_data.userData

      tax_filing.estimator_status = data.dig('operational',
                                             'taxPlanningData',
                                             'appStatus')

      amt = data.dig('userData',
                     'operational',
                     'taxPlanningData',
                     'estimatedTaxOutcome')

      tax_filing.estimator_updated_at = Time.current

      if amt
        tax_filing.estimator_amount_in_cents = (BigDecimal(amt) * 100).to_i * -1
      end

      tax_filing.save
    end

    def update_filings
      if tax_filing.status.in?(%w[COMPLETED BILLING_FAILED]) ||
         tax_filing.locked?
        return
      end

      handle_filing_statuses

      tax_filing.update(
        raw_data: parser.data,
        filing_type: filing_status,
        state_filed_in: filing_state,
        state_return_status: state_status,
        federal_return_status: fed_status,
        last_state_submission_date: state_submission_date,
        last_federal_submission_date: fed_submission_date,
        federal_tax_liability:
          if fed_tax_liability.present?
            (BigDecimal(fed_tax_liability) * 100).to_i
          else
            fed_tax_liability
          end,
        state_tax_liability:
          if state_tax_liability.present?
            (BigDecimal(state_tax_liability) * 100).to_i
          else
            state_tax_liability
          end,
        only_filing_federal: !filing_state_taxes?,
        last_data_update_at: Time.current
      )
    end

    def handle_filing_statuses
      return if tax_filing.status == 'BILLING_FAILED'

      if all_accepted? || (federal_accepted? && !filing_state_taxes?)
        previous_status = tax_filing.status
        tax_filing.update(
          status: 'ACCEPTED',
          filing_completed_at: tax_filing.filing_completed_at || Time.current
        )
        if previous_status != 'ACCEPTED'
          tax_filing.filing_users.map do |u|
            ActivityEvent.create(
              user: u,
              event: Activity::TaxesPlus::Completed::EVENT,
              meta: {
                tax_filing_id: tax_filing.id
              }
            )
          end
        end
        return
      end

      if atleast_one_rejected?
        previous_status = tax_filing.status
        tax_filing.update(status: 'REJECTED')
        if previous_status != 'REJECTED'
          tax_filing.filing_users.map do |u|
            ActivityEvent.create(
              user: u,
              event: Activity::TaxesPlus::Rejected::EVENT,
              meta: {
                tax_filing_id: tax_filing.id
              }
            )
          end
        end
        return
      end

      if atleast_one_canceled?
        tax_filing.update(
          status: 'CANCELLED',
          filing_cancelled_at: tax_filing.filing_canceled_at || Time.current
        )
        return
      end

      if atleast_one_filed?
        tax_filing.update(
          status: 'FILED',
          filing_submitted_at: tax_filing.filing_submitted_at || Time.current
        )
        return
      end

      return unless atleast_one_in_progress?

      tax_filing.update(
        status: 'IN_PROGRESS',
        filing_started_at: tax_filing.filing_started_at || Time.current
      )
      nil
    end
  end
end
