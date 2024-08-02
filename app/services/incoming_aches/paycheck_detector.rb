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

    attr_reader :incoming_ach_data

    def initialize(incoming_ach_data:)
      @incoming_ach_data = incoming_ach_data
    end

    def detected?
      return false if incoming_ach_data.debit?
      return true if paycheck_company_desc?
      return false if ignore_company_desc?
      return false unless schedule_qualifies?

      true
    end

    def paycheck_company_desc?
      PAYCHECK_DESC_MATCHER.match?(incoming_ach_data.company_desc)
    end

    def ignore_company_desc?
      NON_PAYCHECK_DESC_MATCHER.match?(incoming_ach_data.company_desc)
    end

    def schedule_qualifies?
      false if incoming_ach_data.similar_records.empty?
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
      @detected_frequency ||= RecurringDeposits::ScheduleDeriver.new(
        dates: [
          incoming_ach_data.effective_date,
          *incoming_ach_data.similar_records.map(&:effective_date)
        ]
      ).frequency
    end
  end
end
