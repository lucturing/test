module Predictive
  class PaycheckStreamCreator
    attr_reader :stream, :prediction_item, :errors, :possible_trans

    delegate :account, to: :stream

    def initialize(stream:)
      @stream = stream
      @prediction_item = PredictionItem.find_by(source: stream)
      @possible_trans = []
      @errors = []
    end

    def process
      if prediction_item
        prediction_item.update(
          amount_in_cents: stream.latest_amount_in_cents
        )
      else
        @prediction_item ||=
          PredictionItem.create(
            source: stream,
            account: stream.account,
            amount_in_cents: stream.latest_amount_in_cents,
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

      return if prediction_item.resolved?

      return unless prediction_item.persisted?
      return unless stream.automatable?

      next_date = stream.next_occurrence_at

      # No need to create a possible transaction if the next date is in the past
      return if next_date&.before?(Date.current)
      return unless next_date&.before?(account.bill_reserve_window_end)

      pt =
        PossibleTran.find_by(
          account:,
          prediction_item:,
          occurred_at: next_date
        )
      if pt.present?
        pt.update(expired_at: nil)
      else
        begin
          pt =
            PossibleTran.create(
              account:,
              prediction_item:,
              occurred_at: next_date,
              expire_on: next_date + 1.day,
              name: stream.company_name,
              amount_in_cents: stream.latest_amount_in_cents,
              description: stream.company_desc,
              owner_id: stream.owner_id,
              zeta_ownership: false,
              category: ::Category.create_new_or_find_existing(
                name: 'paycheck'
              )
            )
        rescue ActiveRecord::RecordNotUnique
          pt =
            PossibleTran.find_by(
              account:,
              prediction_item:,
              occurred_at: next_date
            )

          unless pt.persisted?
            @errors << pt.errors.full_messages
            nil
          end
        end
      end
    end
  end
end
