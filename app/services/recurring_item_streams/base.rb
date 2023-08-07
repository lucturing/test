module RecurringItemStreams
  class Base
    attr_reader :account

    def initialize(account:)
      @account = account
      @items = []
    end

    def clean_name_distribution
      if !@distribution
        @distribution = Hash.new(0)
        transactions.each do |transaction|
          key = transaction.processed_name
          if @distribution.has_key?(key)
            @distribution[key][:count] += 1
            @distribution[key][:transactions] << transaction
          else
            @distribution[key] = { count: 1, transactions: [transaction] }
          end
        end
        @distribution = @distribution.sort_by { |k, v| v[:count] }.reverse.to_h
      end
      @distribution
    end
  end
end
