module Statements
  class Upserter
    attr_reader :account, :month, :year

    def initialize(account:, month:, year:)
      @account = account
      @month = month
      @year = year
    end

    def statement_date
      Date.parse("#{year}-#{month}-01")
    end

    def process
      unless Statement.where(
               account: account,
               date: statement_date,
               scope: 'monthly_statement'
             )
        return false
      end
      upload_pdf
    end

    def upload_pdf
      SecureFiles::UserFilesUploader.new(file: temp_file, file_name: file_name)
        .process
    end

    def pdf_data
      @pdf ||= WickedPdf.new.pdf_from_string(html_data)
    end

    def html_data
      @html_data ||=
        Generator.new(
          account: account,
          start_date: statement_date.beginning_of_month,
          end_date: statement_date.end_of_month
        ).html_data
    end

    def file_name
      @file_name ||=
        "#{account.tp_id}-monthly-statement-#{statement_date.month}-#{statement_date.year}-#{Time.current.to_i}.pdf"
    end

    def temp_file
      @temp_file ||= File.open(file_path, 'wb') { |f| f << pdf_data }
    end

    def file_path
      @file_path ||= "#{Rails.root}/tmp/#{file_name}"
    end
  end
end
