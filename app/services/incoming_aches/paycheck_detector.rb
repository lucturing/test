module IncomingAches
  class PaycheckDetector
    attr_reader :incoming_ach_datum, :force_detection

    delegate :earliest_date, :latest_date, :day_one, :day_two,
             to: :schedule_deriver

    def initialize(incoming_ach_datum:, force_detection: false)
      @incoming_ach_datum = incoming_ach_datum
      @force_detection = force_detection
    end

    def detected?
      return true if force_detection
      return false if incoming_ach_datum.debit?
      return true if incoming_ach_datum.paycheck_stream.present?
      return true if paycheck_stream_exists?
      return true if incoming_ach_datum.paycheck_detected
      return false unless schedule_qualifies?

      true
    end

    def paycheck_stream_exists?
      PaycheckStream.exists?(
        account: incoming_ach_datum.account,
        company_external_id: incoming_ach_datum.company_external_id,
        name: incoming_ach_datum.name,
        company_name: incoming_ach_datum.company_name
      )
    end

    def schedule_qualifies?
      return false if incoming_ach_datum.similar_records.where(
        effective_date: 3.months.ago..Date.current
      ).empty?

      detected_frequency.in?(
        [
          RecurringDeposits::ScheduleDeriver::WEEKLY,
          RecurringDeposits::ScheduleDeriver::EVERY_OTHER_WEEK,
          RecurringDeposits::ScheduleDeriver::SEMI_MONTHLY,
          RecurringDeposits::ScheduleDeriver::MONTHLY
        ]
      )
    end

    def detected_frequency
      @detected_frequency ||= schedule_deriver.frequency
    end

    def schedule_deriver
      @schedule_deriver ||= RecurringDeposits::ScheduleDeriver.new(
        dates: incoming_ach_datum
          .self_and_similar_records
          .not_failed
          .credit
          .where(effective_date: 3.months.ago..Date.current)
          .pluck(:effective_date)
      )
    end
  end
end
