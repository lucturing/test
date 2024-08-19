module IncomingAches
  class PaycheckDetector
    NON_PAYCHECK_COMPANY_DESCS = [
      'TAX',
      'P2P',
      'CASHOUT',
      'ACCTVERIFY',
      'Cash App',
      'Transfer',
      'Venmo',
      'Zelle',
      'PayPal',
      'Chime',
      'Refund',
      'Apple Cash',
      'GoFundMe'
    ].freeze
    NON_PAYCHECK_DESC_MATCHER = Regexp
      .union(NON_PAYCHECK_COMPANY_DESCS.map do |desc|
               /#{desc}/i
             end)
    PAYCHECK_COMPANY_DESCS = [
      'PAYROLL',
      /\bDIR(?:ECT)? ?DEP(?:OSIT)?\b/i,
      'ADP',
      'SALARY'
    ].freeze
    PAYCHECK_DESC_MATCHER = Regexp
      .union(PAYCHECK_COMPANY_DESCS.map do |desc|
        desc.is_a?(Regexp) ? desc : /#{desc}/i
      end)

    attr_reader :incoming_ach_datum

    delegate :earliest_date, :latest_date, :day_one, :day_two,
             to: :schedule_deriver

    def initialize(incoming_ach_datum:)
      @incoming_ach_datum = incoming_ach_datum
    end

    def detected?
      return true if incoming_ach_datum.paycheck_stream.present?
      return true if paycheck_stream_exists?
      return false if incoming_ach_datum.debit?
      # Add check for sec code?
      return true if paycheck_company_desc?
      return false if ignore_company_desc?
      return false unless schedule_qualifies?

      true
    end

    def paycheck_stream_exists?
      PaycheckStream.exists?(
        account: incoming_ach_datum.account,
        company_external_id: incoming_ach_datum.company_external_id,
        name: incoming_ach_datum.name
      )
    end

    def paycheck_company_desc?
      PAYCHECK_DESC_MATCHER.match?(incoming_ach_datum.company_desc)
    end

    def ignore_company_desc?
      NON_PAYCHECK_DESC_MATCHER.match?(incoming_ach_datum.company_desc)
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
