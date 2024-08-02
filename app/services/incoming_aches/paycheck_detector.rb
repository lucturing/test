# Paycheck uniqueness should be determined based on Company External ID & Name to ensure we’re handling two people working at the same company. See this document for more details

# Service should take an incoming ACH record and determine if it’s likely a paycheck using the following criteria:

# Is this a credit to the account?

# Is there an existing paycheck stream that matches this company + name for this account? →
# UPDATE
# Does the company_desc contain TAX, P2P, CASHOUT, ACCTVERIFY, Cash App, Transfer, Venmo, Zelle, PayPal, Chime, Refund, Apple Cash, or GoFundMe?  →
# ignore
# Does the company_desc contain PAYROLL, DIR DEP/DIRECT DEPOSIT, ADP, or SALARY? →
# UPSERT
#
# If the company_desc does not contain any of the above, evaluate the schedule of like incoming ACH data to see if it matches up with a paycheck-like schedule.
# Has this incoming ACH only happened once? →
# ignore
# If this account has received more than one matching record from this company, does it match up with a valid schedule? One of weekly, semi-monthly, every-other-week, or monthly. →
# upsert
# ignore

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
