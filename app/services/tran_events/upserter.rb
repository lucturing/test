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
      # new creation of this tran event.
      #
      # There are several types of transaction workflows:
      # single message and double message
      # you can have a hold -> hold_release -> clearance for normal card swipes
      # but then if that tx gets refunded, youll have a new trace_id but only the cleance stage.
      # This is the single vs double message. Single is just "auth and clear" or just "clear" all at once
      #
      # Additionally, some never go to clearance, you can see a hold -> hold_release and thats the end.
      # Hulu does this for checking your account has money in it before letting you save that payment method.
      # the Hold processor creates a pending transaction
      # the hold release unflags pending on the transaction
      # clearance updates the final amounts & details
      # clearance is also intelligent about knowing that if the tx doesnt exist (b/c its the only event in the series)
      # to attempt a transaction create, but if that fails b/c of unique validations, stop there. If the
      # create succeeds, its not pending, but the final form.
      # The hold processor does _not_ do data updates so as to not overwrite data.
      #
      # TL;DR facts:
      # the amount can change between hold and clearance - e.g. leaving a tip at a restaurant
      # you can have a hold and hold release only w/ no money processed
      # you can have a full hold, hold_release, and clearing event chain.
      # you can have a single clearing event chain.
      # trace ID indicates its card transaction related, but doesnt necessarily have a card event

      # the type processor should always return the transaction result
      type_processor
        .new(tran_event: tran_event, data: data)
        .process
        .tap do |tx|
          # TODO: Move to after card event synced w/TX
          # If the newly-created transaction has card trace data, submit hold/clearance data to our fraud partner
          if tx&.external_trace_id.present?
            Fraud::SubmitCardTransactionJob.perform_later(tx_id: tx.id)
          end
        end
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
