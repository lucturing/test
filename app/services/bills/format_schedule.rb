module Bills
  class FormatSchedule
    attr_reader :bill, :dates

    def initialize(bill:, dates: [])
      @bill = bill
      @dates = dates
    end

    def as_json
      dates.map { |due_date| { due_date: due_date } }
    end
  end
end
