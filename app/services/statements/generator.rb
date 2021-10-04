module Statements
  class Generator
    include ApplicationHelper
    attr_reader :account, :start_date, :end_date

    def initialize(account:, start_date:, end_date:)
      @account = account
      @start_date = start_date
      @end_date = end_date
    end

    def html_data
      ERB
        .new(
          File.read("#{Rails.root}/app/views/pdfs/account_statement.html.erb")
        )
        .result(binding)
    end

    def render(args)
      if args.is_a?(String)
        ERB.new(file_content_for(args)).result(binding)
      else
        if args[:partial]
          sp = args[:partial].split('/')
          l = sp.length
          path = sp[0...l - 1]
          path << "_#{sp.last}"
          ERB.new(file_content_for(path.join('/'))).result(binding)
        else
          ''
        end
      end
    end

    def file_content_for(partial)
      File.read("#{Rails.root}/app/views/pdfs/statements/#{partial}.html.erb")
    end

    def transactions
      @transactions ||=
        account
          .trans
          .real
          .not_hold
          .where(occurred_at: start_date..end_date)
          .order(:occurred_at)
    end

    def balance_calc
      @balance_calc ||=
        Accounts::CycleBalances.new(
          account: account,
          start_date: start_date,
          end_date: end_date
        )
    end
  end
end
