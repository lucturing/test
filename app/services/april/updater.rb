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

    def process(reenqueue_jobs: true)
      return if tax_filing.status == 'COMPLETED'

      # no need to update locked filings - the parent has all the data.
      return if tax_filing.locked?
      raise SafeJobRetryError unless parser.data # in case nil from rate limiting

      tax_filing.update(
        raw_data: parser.data,
        state_filed_in: filing_state,
        filing_type: filing_status,
        last_data_update_at: Time.current
      )

      unless TaxFiling::FILING_TYPES.include?(tax_filing.filing_type)
        reenqueue_updater if reenqueue_jobs
        return
      end

      handle_statuses

      tax_filing.update(
        state_return_status: state_status,
        federal_return_status: fed_status,
        last_state_submission_date: state_submission_date,
        last_federal_submission_date: fed_submission_date,
        federal_tax_liability: fed_tax_liability,
        state_tax_liability: state_tax_liability,
        only_filing_federal: !filing_state_taxes?
      )

      if reenqueue_jobs
        reenqueue_updater unless tax_filing.status == 'COMPLETED'
      end
    end

    def reenqueue_updater
      if tax_filing.updated_at.before?(30.days.ago)
        April::UpdaterJob.set(wait: 6.hours).perform_later(id: tax_filing.id)
      elsif tax_filing.updated_at.before?(2.days.ago)
        April::UpdaterJob.set(wait: 1.hour).perform_later(id: tax_filing.id)
      else
        April::UpdaterJob.set(wait: 1.minutes).perform_later(id: tax_filing.id)
      end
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
      end

      if atleast_one_filed?
        tax_filing.update(
          status: 'FILED',
          submitted_at: tax_filing.submitted_at || Time.current
        )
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
      end

      if atleast_one_in_progress?
        tax_filing.update(
          status: 'IN_PROGRESS',
          filing_started_at: Time.current
        )
      end

      if atleast_one_canceled?
        tax_filing.update(
          status: 'CANCELLED',
          filing_cancelled_at: Time.current
        )
      end
    end
  end
end
