module AutomationInstances
  class Upserter
    attr_reader :automation_rule

    delegate :automation, :next_schedule_date,
             to: :automation_rule
    delegate :last_uncanceled_process_date, to: :automation

    def initialize(automation_rule:)
      @automation_rule = automation_rule
    end

    def automation_instance
      @automation_instance ||=
        AutomationInstance.find_or_initialize_by(
          automation_rule:,
          process_on: date
        )
    end

    def process
      upsert(date: next_date)

      # ensure theres a non-canceled future instance
      if AutomationInstance
         .where(automation_rule:)
         .upcoming
         .not_canceled
         .empty?
        schedule = automation_rule.schedule
        future_instance = nil
        i = 1
        while (future_instance.nil? || future_instance.status != 'pending') &&
              i < schedule.length
          future_instance = upsert(date: schedule[i])
          i += 1
        end
      end

      automation_instance
    end

    def next_date
      if last_uncanceled_process_date.nil? || last_uncanceled_process_date == next_schedule_date
        return next_schedule_date
      end

      last_processed_with_buffer = last_uncanceled_process_date + AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days

      if next_schedule_date.before?(last_processed_with_buffer)
        automation.schedule_calc.date_after(date: last_processed_with_buffer)
      else
        next_schedule_date
      end
    end

    def upsert(date:)
      if date.nil?
        raise ArgumentError, 'AutomationInstance process_on date cannot be nil'
      end

      @automation_instance =
        AutomationInstance.find_or_initialize_by(
          automation_rule:,
          process_on: date
        )

      if automation_instance.processed_at.present? ||
         automation_instance.status != AutomationInstance::PENDING
        return nil
      end

      begin
        automation_instance.save
      rescue ActiveRecord::RecordNotUnique
        @automation_instance =
          AutomationInstance.find_or_initialize_by(
            automation_rule:,
            process_on: date
          )
      end
      automation_instance
    end
  end
end
