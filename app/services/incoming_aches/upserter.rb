module IncomingAches
  class Upserter
    include ApplicationHelper
    attr_reader :data, :record

    def initialize(data:, account: nil)
      @data = OpenStruct.new(data)
      @account = account
    end

    def record
      @record ||= IncomingAchDatum.find_or_initialize_by(external_id: data.id)
    end

    def account
      @account ||= Account.find_by(tp_id: data.account_id)
    end

    def process
      # safety check since we're optionally accepting an account to save on lookups
      return unless data.id && account.tp_id == data.account_id

      amt = dollars_to_cents_int(data.amount)
      amt *= -1 if data.direction == 'debit'

      is_new_record = record.new_record?

      record.update(
        account:,
        amount_in_cents: amt,
        account_type: data.account_type,
        bank_external_id: data.bank_id,
        company_desc: data.company_desc,
        company_external_id: data.company_id,
        company_name: data.company_name,
        description: data.description,
        direction: data.direction,
        effective_date: data.effective_date,
        external_created_at: data.created_at,
        external_updated_at: data.updated_at,
        name: data.name,
        org_id: data.org_id,
        original_transaction_id: data.original_transaction_id,
        related_transaction_ids: data.related_transaction_ids,
        sec_code: data.sec_code,
        status: data.status,
        trace_number: data.trace_number,
        transaction_code: data.transaction_code,
        nacha_body: data.nacha_body || {}
      )

      IdentityMatcher.new(record:).process if is_new_record
      if is_new_record || record.saved_change_to_status?
        paycheck_detector = IncomingAches::PaycheckDetector.new(incoming_ach_datum: record)
        if paycheck_detector.detected?
          upserter = PaycheckStreams::Upserter.new(
            incoming_ach_datum: record,
            paycheck_detector:
          )
          upserter.process

          # if upserter.stream&.persisted? && is_new_record
          # check to see if we need to update any automation instances
          # PaycheckStreams::AutomationUpdater.new(
          #   incoming_ach_datum: record,
          #   paycheck_stream: upserter.stream
          # ).process
          # end
        end
      end
      return if record.tran

      matching_tran&.update(incoming_ach_datum: record)
    end

    def matching_tran
      @matching_tran ||= if record.original_transaction_id
                           Tran.find_by(tp_id: record.original_transaction_id)
                         end
    end
  end
end
