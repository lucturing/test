module Accounts
  class TransferVelocityComparator
    CREDIT_LIMIT_IN_CENTS = 1_000_000 # $10,000
    DEBIT_LIMIT_IN_CENTS = 1_000_000 # $10,000

    attr_reader :account, :schedule, :transfer_type, :obj_to_exclude

    def initialize(account:, schedule:, transfer_type:, obj_to_exclude: nil)
      @account = account
      @schedule = schedule
      @transfer_type = transfer_type
      @obj_to_exclude = obj_to_exclude
      unless transfer_type.in?(%i[credit debit])
        raise Exception.new('transfer_type must be one of :credit or :debit')
      end
      unless schedule.is_a?(Array) && schedule[0].keys.present?
        raise Exception.new(
                'Provided schedule must be an array of objects with date keys and amount values'
              )
      end
    end

    def range_end
      @range_end ||=
        schedule.map(&:keys).flatten.map { |d| Time.parse(d) }.sort.last
    end

    def existing_schedule
      @existing_schedule ||=
        TransferVelocityDeducer.new(
          account: account, obj_to_exclude: obj_to_exclude
        ).schedule(range_end: range_end)[
          transfer_type
        ]
    end

    def limit
      @limit ||=
        transfer_type == :credit ? CREDIT_LIMIT_IN_CENTS : DEBIT_LIMIT_IN_CENTS
    end

    def has_conflicts?
      conflicts.present?
    end

    # returns array of conflicting dates based on type.
    # type options are :credit and :debit
    def conflicts
      return @conflicts if @conflicts
      @conflicts = []
      schedule.map do |segment|
        date = segment.keys[0]
        amount = segment[date]

        # we use 00:00:00 UTC on the date of processing for comparisons
        date_to_s = Time.parse(date).in_time_zone('UTC').beginning_of_day.to_s
        if existing_schedule.has_key? date_to_s
          if existing_schedule[date_to_s] + amount > limit
            @conflicts << date_to_s
          end
        end
      end
      @conflicts
    end
  end
end
