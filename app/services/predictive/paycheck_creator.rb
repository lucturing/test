module Predictive
  class PaycheckCreator
    attr_reader :stream, :prediction_item, :errors, :possible_trans

    def initialize(stream:)
      @stream = stream
      @prediction_item = PredictionItem.find_by(source: stream)
      @possible_trans = []
      @errors = []
    end

    def process
      return if PaycheckStream.paychecks_enabled?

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
        prediction_item.possible_trans.not_expired.update_all(
          expired_at: Time.current
        )
      end

      # it is possible that direct deposits to the account may stop
      # e.g. job change, termination, time off, moving away from Zeta
      return if prediction_item.resolved?

      return unless prediction_item.persisted? && scheduler
      return unless stream.trans.present?

      scheduler
        .schedule
        .select { |d| d <= prediction_item.account.bill_reserve_window_end }
        .map do |expected_date|
          pt =
            PossibleTran.find_by(
              account: prediction_item.account,
              prediction_item:,
              occurred_at: expected_date
            )
          if pt
            if pt.occurred_at.after? stream.trans.maximum(:occurred_at)
              pt.update(expired_at: nil)
            end
          else
            begin
              pt =
                PossibleTran.create(
                  account: prediction_item.account,
                  prediction_item:,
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
              pt =
                PossibleTran.find_by(
                  account: prediction_item.account,
                  prediction_item:,
                  occurred_at: expected_date
                )
            end
          end

          return nil unless pt

          unless pt.persisted?
            @errors << pt.errors.full_messages
            return nil
          end
          @possible_trans << pt
        end
      @possible_trans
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
