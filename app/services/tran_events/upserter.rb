module TranEvents
  class UpserterError < StandardError
  end

  class Upserter
    attr_reader :account, :data, :tx

    def initialize(account:, data:)
      @account = account
      @data = OpenStruct.new(data)
    end

    def tran_event
      @tran_event ||= TranEvent.find_or_initialize_by(external_id: data.id)
    end

    def process
      # no need to do an update on it, data should be immutable
      return tran_event.tran if tran_event.persisted? && tran_event.tran

      begin
        tran_event.update(
          account: account,
          trace_id: data.trace_id,
          account_balance_in_cents: (BigDecimal(data.balance) * 100).to_i,
          amount_in_cents: (BigDecimal(data.amount) * 100).to_i,
          check_number: data.check_number,
          date: data.date,
          desc: data.desc,
          extended_timestamp: data.extended_timestamp,
          external_type: data.type,
          fingerprint: data.fingerprint,
          summary: data.summary,
          ach_id: data.ach_id,
          billpay_payment_id: data.billpay_payment_id,
          book_id: data.book_id,
          check_id: data.check_id,
          wire_id: data.wire_id,
          type_source: data.type_source,
          related_transfer_ids: data.related_transfer_ids || []
        )
      rescue ActiveRecord::RecordNotUnique
        @tran_event = TranEvent.find_by(external_id: data.id)
        return tran_event.tran
      end

      # By design, because we have a unique index required on
      # external_id, we should _only_ get to this phase if this is the
      # new creation of this tran event. The following options
      # should _only_ be performed once, especially the clerance
      # routine as the amounts can change

      # the type processor should always return the transaction result
      type_processor.new(tran_event: tran_event, data: data).process
    end

    def type_processor
      if tran_event.external_type == TranEvent::HOLD_KEY
        # Funds are currently under hold. Generate a pending transaction
        Processors::Hold
      elsif tran_event.external_type == TranEvent::RELEASE_KEY
        # Funds are being released. just connect the tran event to the existing transaction
        Processors::HoldRelease
      else
        # this is for release state. typical type is 'withdrawal' but it potentially could be others
        Processors::Clearance
      end
    end
  end
end
