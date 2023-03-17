module April
  class Updater
    attr_reader :tax_filing, :retriever, :parser

    delegate :filing_status,
             :all_accepted?,
             :atleast_one_filed?,
             :atleast_one_rejected?,
             :atleast_one_in_progress?,
             :atleast_one_canceled?,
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
      @retriever ||= FilingDataRetriever.new(tax_filing: tax_filing)
    end

    def process
      tax_filing.update(next_update_at: nil) # dont put back in the batch unless the timestamp gets set below

      if tax_filing.status.in?(%w[COMPLETED BILLING_FAILED]) ||
           tax_filing.locked?
        return
      end

      # in case nil from rate limiting
      unless parser.data
        ExternalApiLog.create(
          source: tax_filing,
          service: 'april',
          status: 'rate limited'
        )
        raise SafeJobRetryError
      end

      handle_statuses

      next_update_at =
        if tax_filing.status.in?(%w[COMPLETED BILLING_FAILED])
          nil
        elsif tax_filing.status.in?(%w[NOT_STARTED IN_PROGRESS])
          2.hours.from_now
        else
          6.hours.from_now
        end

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
        last_data_update_at: Time.current,
        next_update_at: next_update_at
      )
    end

    def handle_statuses
      return if tax_filing.status == 'BILLING_FAILED'

      if all_accepted? || (federal_accepted? && !filing_state_taxes?)
        previous_status = tax_filing.status
        tax_filing.update(
          status: 'COMPLETED',
          filing_completed_at: tax_filing.filing_completed_at || Time.current
        )
        if previous_status != 'COMPLETED'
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

      if atleast_one_filed?
        tax_filing.update(
          status: 'FILED',
          filing_submitted_at: tax_filing.filing_submitted_at || Time.current
        )
        return
      end

      if atleast_one_in_progress?
        tax_filing.update(
          status: 'IN_PROGRESS',
          filing_started_at: tax_filing.filing_started_at || Time.current
        )
        return
      end

      if atleast_one_canceled?
        tax_filing.update(
          status: 'CANCELLED',
          filing_cancelled_at: tax_filing.filing_canceled_at || Time.current
        )
        return
      end
    end
  end
end
