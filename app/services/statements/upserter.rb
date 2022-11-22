module Statements
  class Upserter
    attr_reader :account, :month, :year, :skip_notifications, :midmonth

    def initialize(
      account:,
      month:,
      year:,
      skip_notifications: false,
      midmonth: false
    )
      @account = account
      @month = month
      @year = year
      @midmonth = midmonth
      @skip_notifications = skip_notifications
    end

    def statement_date
      Date.parse("#{year}-#{month}-01")
    end

    def process
      return false if account.closed?
      if Statement.exists?(
           account: account,
           date: statement_date,
           scope: 'monthly_statement'
         )
        return false
      end
      write_temp_file
      response = uploader.process
      if response
        statement =
          Statement.create(
            account: account,
            date: statement_date,
            scope: 'monthly_statement',
            url: file_name,
            name: statement_date.strftime('%b - %Y')
          )
        # unless skip_notifications
        #   statement.notify_owners if statement.persisted?
        # end
      end
    end

    def uploader
      SecureFiles::StatementsUploader.new(
        file: File.open(file_path),
        file_name: file_name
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
          account: account,
          start_date: statement_date.beginning_of_month,
          end_date: statement_date.end_of_month,
          midmonth: midmonth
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
