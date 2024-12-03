module PaycheckStreams
  class Upserter
    attr_reader :incoming_ach_datum, :errors

    def initialize(incoming_ach_datum:, paycheck_detector: nil)
      @incoming_ach_datum = incoming_ach_datum
      @paycheck_detector = paycheck_detector
      @errors = []
    end

    def process
      unless paycheck_detector.detected?
        @errors << { paycheck: 'not detected' }
        return false
      end

      stream.tap do |s|
        # log if frequency is changing
        if s.frequency != paycheck_detector.detected_frequency
          log_frequency_change
        end
        run_predictions = !s.new_record?
        if s.update(**update_params)
          s.run_predictions if run_predictions
          return s
        end

        @errors << s.errors.full_messages
        return false
      end
    end

    def stream
      @stream ||= PaycheckStream.find_or_initialize_by(
        account: incoming_ach_datum.account,
        name: incoming_ach_datum.name,
        company_external_id: incoming_ach_datum.company_external_id,
        company_name: incoming_ach_datum.company_name
      )
    end

    def paycheck_detector
      @paycheck_detector ||= ::IncomingAches::PaycheckDetector.new(
        incoming_ach_datum:
      )
    end

    def update_params
      {
        day_one: new_day_one,
        day_two: new_day_two,
        company_desc: incoming_ach_datum.company_desc,
        first_occurrence_at: incoming_ach_data.minimum(:effective_date),
        frequency: new_valid_frequency,
        last_occurrence_at: incoming_ach_data.maximum(:effective_date),
        latest_amount_in_cents: incoming_ach_datum.amount_in_cents,
        average_amount_in_cents: incoming_ach_data.average(:amount_in_cents),
        incoming_ach_datum_ids: incoming_ach_data.pluck(:id),
        owner: matching_owner
      }
    end

    def matching_owner
      best_user_id_match = ((incoming_ach_datum.confidence_scores || {}).map do |set|
        [set['id'], set['total']]
      end.select do |arr|
        arr[1] > 0
      end.sort_by do |a|
        a[1]
      end.last || [])[0]

      return nil unless best_user_id_match

      incoming_ach_datum.account.users.find_by(id: best_user_id_match)
    end

    def incoming_ach_data
      @incoming_ach_data ||= incoming_ach_datum.self_and_similar_records
    end

    def last_occurrence_at
      @last_occurrence_at ||= incoming_ach_data.maximum(:effective_date)
    end

    def new_day_one
      return paycheck_detector.day_one if paycheck_detector.schedule_qualifies?

      case new_valid_frequency
      when RecurringDeposits::ScheduleDeriver::WEEKLY,
          RecurringDeposits::ScheduleDeriver::EVERY_OTHER_WEEK
        last_occurrence_at.wday + 1
      else
        last_occurrence_at.day
      end
    end

    def new_day_two
      case new_valid_frequency
      when RecurringDeposits::ScheduleDeriver::WEEKLY,
          RecurringDeposits::ScheduleDeriver::EVERY_OTHER_WEEK
        nil
      else
        paycheck_detector.day_two
      end
    end

    def new_valid_frequency
      case paycheck_detector.detected_frequency
      when RecurringDeposits::ScheduleDeriver::WEEKLY,
        RecurringDeposits::ScheduleDeriver::EVERY_OTHER_WEEK,
        RecurringDeposits::ScheduleDeriver::SEMI_MONTHLY,
        RecurringDeposits::ScheduleDeriver::MONTHLY
        paycheck_detector.detected_frequency
      else
        if stream.automations.active.not_deleted.exists?
          ErrorLog.create(
            source: incoming_ach_datum,
            location: "#{self.class}#new_valid_frequency",
            message: "Invalid frequency for automation detected: #{paycheck_detector.detected_frequency}",
            data: {
              incoming_ach_datum_id: incoming_ach_datum.id,
              paycheck_stream_id: stream.id,
              account_id: incoming_ach_datum.account_id,
              detected_frequency: paycheck_detector.detected_frequency,
              original_frequency: stream.frequency
            }
          )
        end

        'every_other_week'
      end
    end

    def log_frequency_change
      SystemLog.create(
        context: 'info',
        event: 'paycheck_stream_frequency_change',
        message: 'Paycheck stream frequency change detected',
        source: stream,
        data: {
          old_frequency: stream.frequency,
          new_frequency: paycheck_detector.detected_frequency
        }
      )
    end
  end
end
