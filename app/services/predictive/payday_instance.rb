module Predictive
  class PaydayInstance
    attr_reader :payday, :errors, :possible_trans

    def initialize(payday:)
      @payday = payday
      @possible_trans = []
      @errors = []
    end

    def process
      prediction_item.update(
        account: payday.paycheck.account,
        amount_in_cents: payday.paycheck.amount_in_cents,
        amount_type: 'credit',
        code: 'payday',
        confidence_score: 100,
        status: 'active'
      )

      prediction_item.possible_trans.not_expired.update_all(
        expired_at: Time.current
      )

      if payday.processed_at? || payday.canceled? || payday.expired? ||
           payday.sent?
        prediction_item.resolve
      end

      @possible_trans =
        if payday.processed_at? || payday.canceled? || payday.expired? ||
             payday.sent?
          []
        else
          # First, the payday itself
          payday_tran =
            PossibleTran
              .find_or_initialize_by(
                account: prediction_item.account,
                prediction_item: prediction_item,
                occurred_at: payday.process_on,
                idempotency_key:
                  [
                    prediction_item.id,
                    payday.process_on.to_date.to_fs(:db),
                    prediction_item.account_id
                  ].join('.')
              )
              .tap do |pt|
                pt.update(
                  name: payday.paycheck.name,
                  expired_at: nil,
                  amount_in_cents: payday.paycheck.amount_in_cents
                )
              end

          # next, all external transfers where money is leaving the account
          payday
            .processable_disbursements
            .filter { |d| d['to_type'].in?([Counterparty.name, Account.name]) }
            .map do |disbursement|
              to =
                disbursement['to_type'].constantize.find(disbursement['to_id'])
              ikey =
                [
                  prediction_item.id,
                  payday.process_on.to_fs(:db),
                  payday.paycheck.account_id,
                  to.class.name,
                  to.id
                ].join('.')
              PossibleTran
                .find_or_initialize_by(
                  account: prediction_item.account,
                  prediction_item: prediction_item,
                  occurred_at: payday.process_on,
                  idempotency_key: ikey
                )
                .tap do |pt|
                  pt.update(
                    expired_at: nil,
                    amount_in_cents: disbursement['amount_in_cents'] * -1,
                    name:
                      if to.is_a?(Counterparty)
                        Namers::Transfers::Ach.new(
                          transfer: OpenStruct.new(to: to)
                        ).predictive_name
                      else
                        Namers::Transfers::Book.new(
                          transfer:
                            OpenStruct.new(
                              to_account: to,
                              amount_in_cents: disbursement['amount_in_cents']
                            )
                        ).predictive_name
                      end
                  )
                end
            end
        end
    end

    def prediction_item
      @prediction_item ||=
        begin
          RedisMutex.with_lock(
            "prediction_item.payday_instance.#{payday.id}"
          ) do
            if PredictionItem.exists?(source: payday)
              return PredictionItem.find_by(source: payday)
            end
            PredictionItem.create(
              source: payday,
              account: payday.paycheck.account,
              amount_in_cents: payday.amount_in_cents,
              amount_type: 'credit',
              code: 'payday',
              confidence_score: 100,
              status: 'active'
            )
          rescue ActiveRecord::RecordNotUnique
            PredictionItem.find_by(source: payday)
          end
        end
    end
  end
end
