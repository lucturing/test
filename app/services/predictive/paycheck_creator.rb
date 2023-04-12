module Predictive
  class PaycheckCreator
    attr_reader :stream, :prediction_item, :errors, :possible_tran

    def initialize(stream:)
      @stream = stream
      @prediction_item = PredictionItem.find_by(source: stream)
      @errors = []
    end

    def process
      if prediction_item
        prediction_item.update(amount_in_cents: stream.last_amount_in_cents)
      else
        @prediction_item ||=
          PredictionItem.create(
            source: stream,
            account: stream.source,
            amount_in_cents: stream.last_amount_in_cents,
            amount_type: 'credit',
            code: 'paycheck',
            confidence_score: 100,
            status: 'active'
          )
      end

      if stream.trans.present?
        prediction_item
          .possible_trans
          .not_expired
          .where('occurred_at <= ?', stream.trans.maximum(:occurred_at))
          .update_all(expired_at: Time.current)
      end

      return unless prediction_item.persisted? && scheduler
      return if prediction_item.resolved?

      # it is possible that direct deposits to the account may stop
      # e.g. job change, termination, time off, moving away from Zeta
      expected_date = scheduler.projected_next_day
      if expected_date <= Date.today
        @errors << ["#{expected_date} is in the past."]
        return nil
      end

      @possible_tran =
        PossibleTran.find_by(
          account: prediction_item.account,
          prediction_item: prediction_item,
          occurred_at: expected_date
        )
      unless possible_tran
        begin
          @possible_tran =
            PossibleTran.create(
              account: prediction_item.account,
              prediction_item: prediction_item,
              occurred_at: expected_date,
              expire_on: expected_date + 1.day,
              name: stream.merchant_name,
              amount_in_cents: stream.last_amount_in_cents,
              description: stream.description,
              owner_id: nil, # will update at some point.
              zeta_ownership: false,
              category: stream.trans.last.category
            )
        rescue ActiveRecord::RecordNotUnique
          @possible_tran =
            PossibleTran.find_by(
              account: prediction_item.account,
              prediction_item: prediction_item,
              occurred_at: expected_date
            )
        end
      end

      return nil unless possible_tran
      unless possible_tran.persisted?
        @errors << possible_tran.errors.full_messages
        return nil
      end
      possible_tran
    end

    # its expected that the stream will get upserted whenever a paycheck arrives updating the transaction ids that are associated with it so we'll have one in the future continually.
    def scheduler
      {
        'monthly' => RecurringItemStreams::PaycheckQualifiers::Monthly,
        'semi_monthly' => RecurringItemStreams::PaycheckQualifiers::SemiMonthly,
        'every_other_week' =>
          RecurringItemStreams::PaycheckQualifiers::EveryOtherWeek,
        'weekly' => RecurringItemStreams::PaycheckQualifiers::Weekly
      }[
        stream.frequency
      ]&.new(trans: stream.trans)
    end
  end
end
