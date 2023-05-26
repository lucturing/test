module PaydayInstances
  class Upserter
    attr_reader :paycheck_rule

    delegate :paycheck, :next_schedule_date, to: :paycheck_rule

    def initialize(paycheck_rule:)
      @paycheck_rule = paycheck_rule
    end

    def payday_instance
      @payday_instance ||=
        PaydayInstance.find_or_initialize_by(
          paycheck_rule: paycheck_rule,
          process_on: date
        )
    end

    def process
      upsert(date: next_schedule_date)

      # ensure theres a non-canceled future instance
      if PaydayInstance
           .where(paycheck_rule: paycheck_rule)
           .upcoming
           .not_canceled
           .empty?
        schedule = paycheck_rule.schedule
        future_instance = nil
        i = 1
        while (future_instance.nil? || future_instance.status != 'pending') &&
                i < schedule.length
          future_instance = upsert(date: schedule[i])
          i += 1
        end
      end

      payday_instance
    end

    def upsert(date:)
      @payday_instance =
        PaydayInstance.find_or_initialize_by(
          paycheck_rule: paycheck_rule,
          process_on: date
        )

      if payday_instance.processed_at.present? ||
           payday_instance.status != PaydayInstance::PENDING
        return false
      end

      begin
        payday_instance.save
      rescue ActiveRecord::RecordNotUnique
        @payday_instance =
          PaydayInstance.find_or_initialize_by(
            paycheck_rule: paycheck_rule,
            process_on: date
          )
      end
      payday_instance
    end
  end
end
