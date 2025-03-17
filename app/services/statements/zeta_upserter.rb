module Statements
  class ZetaUpserter
    attr_reader :account, :month, :year, :midmonth, :statement, :response

    def initialize(
      account:,
      month:,
      year:,
      midmonth: false
    )
      @account = account
      @month = month
      @year = year
      @midmonth = midmonth
    end

    def statement_date
      Date.parse("#{year}-#{month}-01")
    end

    def process(notify_owners: true)
      return false if account.closed?
      if Statement.exists?(
        account:,
        date: statement_date,
        scope: 'monthly_statement'
      )
        return false
      end

      write_temp_file
      @response = uploader.process
      return false unless response

      @statement =
        Statement.create(
          account:,
          date: statement_date,
          scope: 'monthly_statement',
          url: file_name,
          name: statement_date.strftime('%b - %Y')
        )

      return false unless statement.persisted?
      return true unless notify_owners

      account.owners.each do |user|
        key = "account_statement_notification.#{user.id}"

        RedisMutex.with_lock(key) do
          cache = Caching::SimpleValue.new(
            key,
            expire_in: 36.hours
          )
          next if cache.value == 'true'

          cache.set(true)
          AccountMailer.monthly_statement(user:, date: statement_date).deliver
        rescue RedisMutex::LockError
          next
        end
      end
    end

    def uploader
      SecureFiles::StatementsUploader.new(
        file: File.open(file_path),
        file_name:
      )
    end

    def pdf_data
      @pdf ||=
        WickedPdf.new.pdf_from_string(
          html_data,
          margin: {
            top: 0,
            bottom: 0,
            left: 0,
            right: 0
          },
          background: true
        )
    end

    def html_data
      @html_data ||=
        Generator.new(
          account:,
          start_date: statement_date.beginning_of_month,
          end_date: statement_date.end_of_month,
          midmonth:
        ).html_data
    end

    def file_name
      @file_name ||=
        "#{SecureRandom.hex}-monthly-statement-#{statement_date.month}-#{statement_date.year}-#{Time.current.to_i}.pdf"
    end

    def write_temp_file
      File.open(file_path, 'wb') { |f| f << pdf_data }
    end

    def file_path
      @file_path ||= "#{Rails.root}/tmp/#{file_name}"
    end
  end
end
