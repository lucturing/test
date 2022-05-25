module Statements
  class Generator
    include ApplicationHelper
    attr_reader :account, :start_date, :end_date, :midmonth

    def initialize(account:, start_date:, end_date:, midmonth: false)
      @account = account
      @start_date = start_date
      @end_date = end_date
      @midmonth = midmonth
      preload_tp_data
    end

    def preload_tp_data
      %i[routing_number account_number].map do |data_attr|
        tpn = account.tp_data.send(data_attr)
        retry_count = 0
        while !tpn && retry_count < 10
          retry_count += 1
          tpn = account.tp_data(force_refresh: true).send(data_attr)
        end
        if !tpn
          ErrorLog.create(
            location: "#{self.class}#preload_tp_data",
            message: 'Could not load required data from source.',
            data: {
              data_attribute: tpn
            },
            source: account,
            escalation: ErrorLog::SRE_ESCALATION
          )
        end
      end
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
          .not_archived
          .where(occurred_at: balance_calc.range_start..balance_calc.range_end)
          .where.not(amount_in_cents: 0)
          .order(:occurred_at, :created_at) # order by a time so we have a timeseries rather than just by date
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
