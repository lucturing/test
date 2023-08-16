module Predictive
  class AutomationInstance
    attr_reader :automation_instance, :errors, :possible_trans

    def initialize(automation_instance:)
      @automation_instance = automation_instance
      @possible_trans = []
      @errors = []
    end

    def process
      prediction_item.update(
        account: automation_instance.automation.account,
        amount_in_cents: automation_instance.automation.amount_in_cents,
        amount_type: 'credit',
        code: 'automation_instance',
        confidence_score: 100,
        status: 'active'
      )

      prediction_item.possible_trans.not_expired.update_all(
        expired_at: Time.current
      )

      if automation_instance.processed_at? || automation_instance.canceled? ||
           automation_instance.expired? || automation_instance.sent?
        prediction_item.resolve
      end

      @possible_trans =
        if automation_instance.processed_at? || automation_instance.canceled? ||
             automation_instance.expired? || automation_instance.sent?
          []
        else
          # First, the instance itself
          automation_instance_tran =
            PossibleTran
              .find_or_initialize_by(
                account: prediction_item.account,
                prediction_item: prediction_item,
                occurred_at: automation_instance.process_on,
                idempotency_key:
                  [
                    prediction_item.id,
                    automation_instance.process_on.to_date.to_fs(:db),
                    prediction_item.account_id
                  ].join('.')
              )
              .tap do |pt|
                pt.update(
                  name: automation_instance.automation.name,
                  expired_at: nil,
                  amount_in_cents:
                    automation_instance.automation.amount_in_cents
                )
              end

          # next, all external transfers where money is leaving the account
          automation_instance
            .processable_disbursements
            .filter { |d| d.target_type.in?([Counterparty.name, Account.name]) }
            .map do |disbursement|
              to = disbursement.target
              ikey =
                [
                  prediction_item.id,
                  automation_instance.process_on.to_fs(:db),
                  automation_instance.automation.account_id,
                  to.class.name,
                  to.id
                ].join('.')
              PossibleTran
                .find_or_initialize_by(
                  account: prediction_item.account,
                  prediction_item: prediction_item,
                  occurred_at: automation_instance.process_on,
                  idempotency_key: ikey
                )
                .tap do |pt|
                  pt.update(
                    expired_at: nil,
                    amount_in_cents: disbursement.amount_in_cents * -1,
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
                              amount_in_cents: disbursement.amount_in_cents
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
            "prediction_item.automation_instance.#{automation_instance.id}"
          ) do
            if PredictionItem.exists?(source: automation_instance)
              return PredictionItem.find_by(source: automation_instance)
            end
            PredictionItem.create(
              source: automation_instance,
              account: automation_instance.automation.account,
              amount_in_cents: automation_instance.amount_in_cents,
              amount_type: 'credit',
              code: 'automation_instance',
              confidence_score: 100,
              status: 'active'
            )
          rescue ActiveRecord::RecordNotUnique
            PredictionItem.find_by(source: automation_instance)
          end
        end
    end
  end
end
