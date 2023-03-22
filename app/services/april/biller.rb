module April
  class Biller
    attr_reader :tax_filing, :errors

    def initialize(tax_filing:)
      @tax_filing = tax_filing
      @errors = []
    end

    def billable_account
      billable_account =
        if tax_filing.joint?
          tax_filing.user.accounts.joint.open.first
        else
          tax_filing.user.accounts.individual.open.first
        end

      billable_account || tax_filing.user.accounts.open.first
    end

    def eligible?
      tax_filing.successful? && tax_filing.internal_adjustments.empty? &&
        !tax_filing.locked?
    end

    def ikey
      "taxes-#{tax_filing.id}-fee"
    end

    def charger
      @charger ||=
        InternalAdjustments::ChargeCreator.new(
          source: tax_filing,
          billing_account: billable_account,
          ikey: ikey
        )
    end

    def process
      unless eligible?
        @errors << { field: 'tax_filing', error: 'is not eligible for billing' }
        return false
      end

      ia = charger.process
      if charger.errors.present?
        ErrorLog.create(
          location: "#{self.class.name}#process",
          message: 'TaxFiling failed to charge fee',
          data: charger.errors,
          source: tax_filing,
          escalation: ErrorLog::SRE_ESCALATION
        )
        tax_filing.update(billing_status: 'BILLING_FAILED')
        ActivityEvent.create(
          user: tax_filing.user,
          event: Activity::TaxesPlus::BillingFailed::EVENT,
          meta: {
            tax_filing_id: tax_filing.id,
            async: true
          }
        )
        return false
      else
        ia.process
        tax_filing.update(billed_at: Time.current, billing_status: 'COMPLETED')
        return true
      end
    end
  end
end
